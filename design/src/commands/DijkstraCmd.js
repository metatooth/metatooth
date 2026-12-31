import { BufferGeometry } from "three";
import { Line } from "three";
import { LineBasicMaterial } from "three";
import { Matrix4 } from "three";
import { Vector3 } from "three";

import { Command } from "./Command.js";
import { PasteCmd } from "./PasteCmd.js";

import { Graph } from "../Graph.js";
import { MinQueue } from "../MinQueue.js";
import { surfaceMeshes } from "../surfaceMeshes.js";

/**
 * Description: draws the shortest paths along the mesh that follow strokes
 * @constructor
 * @param {Editor} editor the editor the command acts within
 * @param {Array<Vector3[]>} strokes points sampled along each stroke, in
 * world coordinates
 */
function DijkstraCmd(editor, strokes) {
  Command.call(this, editor);
  this.type = "DijkstraCmd";
  this.strokes = strokes;
}

DijkstraCmd.prototype = Object.assign(Object.create(Command.prototype), {
  constructor: DijkstraCmd,

  isDijkstraCmd: true,

  /**
   * The lines are added by a PasteCmd, which is what gets logged for undo.
   */
  execute: function () {
    const mesh = this.editor.component.getObjectByName("maxillary");
    if (!mesh || this.strokes.length === 0) {
      return;
    }

    mesh.updateWorldMatrix(true, false);
    // One graph for every part, in the node's coordinates
    const graph = new Graph();
    surfaceMeshes(mesh).forEach((part) => {
      part.updateMatrix();
      const matrix = part === mesh ? new Matrix4() : part.matrix;
      this.graph(part.geometry, matrix, graph);
    });
    if (graph.count === 0) {
      return;
    }

    const lines = [];
    this.strokes.forEach((stroke) => {
      this.paths(graph, stroke, mesh).forEach((points) => {
        const geometry = new BufferGeometry().setFromPoints(points);
        const material = new LineBasicMaterial({
          color: 0x00bbee,
          linewidth: 5,
        });
        lines.push(new Line(geometry, material));
      });
    });

    if (lines.length > 0) {
      const cmd = new PasteCmd(this.editor, lines);
      cmd.execute();
      cmd.log();
    }
  },

  /**
   * @param {BufferGeometry|Geometry} geometry triangles
   * @param {Matrix4} matrix applied to each vertex
   * @param {Graph} graph to add to
   * @return {Graph} the edges of the triangles
   */
  graph: function (geometry, matrix = new Matrix4(), graph = new Graph()) {
    const corners = this.corners(geometry).map((v) => v.applyMatrix4(matrix));

    for (let i = 0; i < corners.length; i += 3) {
      const [a, b, c] = corners.slice(i, i + 3);
      [a, b, c].forEach((v) => graph.addVertex(v));

      graph.addEdge(a, b);
      graph.addEdge(a, c);
      graph.addEdge(b, c);
    }

    return graph;
  },

  /**
   * @param {BufferGeometry|Geometry} geometry triangles
   * @return {Vector3[]} copies of the corners, three for each triangle
   */
  corners: function (geometry) {
    // Meshes stored inline in a scene are loaded as legacy Geometry
    if (geometry.isGeometry) {
      return [].concat(
        ...geometry.faces.map((face) =>
          [face.a, face.b, face.c].map((i) => geometry.vertices[i].clone()),
        ),
      );
    }

    const triangles = geometry.index ? geometry.toNonIndexed() : geometry;
    const positions = triangles.getAttribute("position");

    return Array.from({ length: positions.count }, (_, i) =>
      new Vector3().fromBufferAttribute(positions, i),
    );
  },

  /**
   * @param {Graph} graph of the mesh, in its local coordinates
   * @param {Vector3[]} stroke in world coordinates
   * @param {Mesh} mesh
   * @return {Array<Vector3[]>} unbroken paths in world coordinates
   */
  paths: function (graph, stroke, mesh) {
    const vertices = stroke.map((point) =>
      graph.nearest(mesh.worldToLocal(point.clone())),
    );

    const paths = [];
    let path = [];
    for (let i = 1; i < vertices.length; i++) {
      const segment = this.dijkstra(graph, vertices[i - 1], vertices[i]);
      if (segment.length === 0) {
        paths.push(path);
        path = [];
      } else {
        path = path.concat(path.length ? segment.slice(1) : segment);
      }
    }
    paths.push(path);

    return paths
      .filter((points) => points.length > 1)
      .map((points) => points.map((v) => mesh.localToWorld(v.clone())));
  },

  /**
   * Perform Dijkstra's algorithm
   * @protected
   * @param {Graph} graph
   * @param {Vector3} source
   * @param {Vector3} target
   * @return {Vector3[]} empty if there is no path
   */
  dijkstra: function (graph, source, target) {
    const sid = graph.id(source);
    const tid = graph.id(target);
    if (sid === undefined || tid === undefined) {
      return [];
    }

    const distances = new Map([[sid, 0]]);
    const frontier = new MinQueue();
    frontier.push(sid, 0);
    const done = new Set();
    const prev = new Map();

    for (let next = frontier.pop(); next; next = frontier.pop()) {
      const { value: uid, priority: distU } = next;
      // A shorter route to this vertex was already expanded
      if (done.has(uid)) {
        continue;
      }

      if (uid === tid) {
        const path = [];
        for (let id = tid; id !== undefined; id = prev.get(id)) {
          path.unshift(graph.get(id));
        }
        return path;
      }

      done.add(uid);

      const u = graph.get(uid);
      graph.adjacency.get(uid).forEach((v) => {
        const vid = graph.id(v);
        const alt = distU + u.distanceTo(v);
        const known = distances.has(vid) ? distances.get(vid) : Infinity;
        if (!done.has(vid) && alt < known) {
          distances.set(vid, alt);
          frontier.push(vid, alt);
          prev.set(vid, uid);
        }
      });
    }

    return [];
  },
});

export { DijkstraCmd };
