import { BufferGeometry } from "three";
import { Mesh } from "three";
import { Object3D } from "three";
import { Vector3 } from "three";

import { Graph } from "../src/Graph.js";
import { DijkstraCmd } from "../src/commands/DijkstraCmd.js";

const v = (x, y) => new Vector3(x, y, 0);

// Two triangles sharing an edge, far outside the old grid, and a third apart
const corners = [
  [v(100, 0), v(101, 0), v(100, 1)],
  [v(101, 0), v(101, 1), v(100, 1)],
  [v(200, 0), v(201, 0), v(200, 1)],
];

const makeGeometry = () =>
  new BufferGeometry().setFromPoints([].concat(...corners));

describe("Graph", () => {
  test("treats points within epsilon as one vertex", () => {
    const graph = new Graph();
    graph.addVertex(v(500, 500));
    graph.addVertex(v(500 + 1e-9, 500));

    expect(graph.count).toBe(1);
    expect(graph.id(v(500 + 1e-9, 500))).toBe(graph.id(v(500, 500)));
    expect(graph.id(v(0, 0))).toBeUndefined();
  });
});

describe("DijkstraCmd", () => {
  const cmd = new DijkstraCmd();
  const graph = cmd.graph(makeGeometry());

  test("uses every triangle", () => {
    expect(graph.count).toBe(7);
  });

  test("finds the shortest path", () => {
    expect(cmd.dijkstra(graph, v(100, 0), v(101, 1))).toHaveLength(3);
  });

  test.each([
    ["an unknown source", v(0, 0), v(100, 0)],
    ["an unknown target", v(100, 0), v(0, 0)],
    ["a disconnected target", v(100, 0), v(200, 0)],
  ])("returns no path for %s", (label, source, target) => {
    expect(cmd.dijkstra(graph, source, target)).toEqual([]);
  });

  test("snaps a stroke to the mesh and logs an undoable paste", () => {
    const mesh = new Mesh(makeGeometry());
    mesh.name = "maxillary";
    mesh.position.set(-100, 0, 0);
    const component = new Object3D();
    component.add(mesh);

    const editor = {
      component,
      addObjects: jest.fn(),
      unidraw: { log: jest.fn() },
    };

    new DijkstraCmd(editor, [[v(0.1, 0), v(0.9, 1)]]).execute();

    const [line] = editor.addObjects.mock.calls[0][0];
    const position = line.geometry.getAttribute("position");
    expect(position.getX(0)).toBe(0);
    expect(position.getX(position.count - 1)).toBe(1);
    expect(editor.unidraw.log.mock.calls[0][0].reversible()).toBe(true);
  });
});
