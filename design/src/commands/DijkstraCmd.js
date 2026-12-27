import { BufferGeometry } from "three";
import { Line } from "three";
import { LineBasicMaterial } from "three";
import { Vector3 } from "three";

import { Command } from "./Command.js";
import { PasteCmd } from "./PasteCmd.js";

import { Graph } from "../Graph.js";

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
    const graph = this.graph(mesh.geometry);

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
   * @param {BufferGeometry} geometry triangles
   * @return {Graph} the edges of the triangles
   */
  graph: function (geometry) {
    const triangles = geometry.index ? geometry.toNonIndexed() : geometry;
    const positions = triangles.getAttribute("position");

    const graph = new Graph();
    for (let i = 0; i < positions.count; i += 3) {
      const [a, b, c] = [0, 1, 2].map((j) =>
        new Vector3().fromBufferAttribute(positions, i + j),
      );
      [a, b, c].forEach((v) => graph.addVertex(v));

      graph.addEdge(a, b);
      graph.addEdge(a, c);
      graph.addEdge(b, c);
    }

    return graph;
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

    const frontier = new Map([[sid, 0]]);
    const done = new Set();
    const prev = new Map();

    while (frontier.size > 0) {
      let uid;
      let distU = Infinity;
      frontier.forEach((value, key) => {
        if (value < distU) {
          distU = value;
          uid = key;
        }
      });

      if (uid === tid) {
        const path = [];
        for (let id = tid; id !== undefined; id = prev.get(id)) {
          path.unshift(graph.get(id));
        }
        return path;
      }

      frontier.delete(uid);
      done.add(uid);

      const u = graph.get(uid);
      graph.adjacency.get(uid).forEach((v) => {
        const vid = graph.id(v);
        const alt = distU + u.distanceTo(v);
        const known = frontier.has(vid) ? frontier.get(vid) : Infinity;
        if (!done.has(vid) && alt < known) {
          frontier.set(vid, alt);
          prev.set(vid, uid);
        }
      });
    }

    return [];
  },
});

export { DijkstraCmd };
