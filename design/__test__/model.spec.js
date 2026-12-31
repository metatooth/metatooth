import { BufferGeometry } from "three";
import { Geometry } from "three";
import { Face3 } from "three";
import { Mesh } from "three";
import { Object3D } from "three";
import { Raycaster } from "three";
import { Vector3 } from "three";
import { STLLoader } from "three/examples/jsm/loaders/STLLoader.js";

import { Catalog } from "../src/Catalog.js";
import { DijkstraCmd } from "../src/commands/DijkstraCmd.js";
import { PasteCmd } from "../src/commands/PasteCmd.js";
import { SaveAsCmd } from "../src/commands/SaveAsCmd.js";
import { VertexManip } from "../src/manipulators/VertexManip.js";

const v = (x, y, z = 0) => new Vector3(x, y, z);

const triangle = (a, b, c) => new BufferGeometry().setFromPoints([a, b, c]);

// Two parts sharing an edge, as loaded from a node with two files
const container = () => {
  const node = new Object3D();
  node.name = "maxillary";
  node.add(new Mesh(triangle(v(0, 0), v(1, 0), v(0, 1))));
  node.add(new Mesh(triangle(v(1, 0), v(1, 1), v(0, 1))));
  return node;
};

const editorFor = (component) => ({
  component,
  addObjects: jest.fn((objects) => objects.forEach((o) => component.add(o))),
  removeObjects: (objects) => objects.forEach((o) => component.remove(o)),
  unidraw: { log: jest.fn() },
});

const ends = (editor) => {
  const [line] = editor.addObjects.mock.calls[0][0];
  line.updateWorldMatrix(true, false);
  const position = line.geometry.getAttribute("position");
  return [0, position.count - 1].map((i) =>
    v(0, 0).fromBufferAttribute(position, i).applyMatrix4(line.matrixWorld),
  );
};

describe("latest revision", () => {
  afterEach(() => jest.restoreAllMocks());

  test("loads the highest number, whatever the order", async () => {
    const load = jest
      .spyOn(STLLoader.prototype, "load")
      .mockImplementation((url, onLoad, onProgress, onError) => onError(url));

    const revisions = [
      { number: 2, location: "https://x/2.stl" },
      { number: 1, location: "https://x/1.stl" },
    ];

    await expect(new Catalog().parseData({ revisions })).rejects.toBe(
      "https://x/2.stl",
    );
    expect(load).toHaveBeenCalledTimes(1);
  });

  test("rejects a plan without revisions", () =>
    expect(new Catalog().parseData({ revisions: [] })).rejects.toThrow(
      "no revisions",
    ));
});

test("pasted objects stay put on a moved model, including on redo", () => {
  const component = new Object3D();
  component.position.set(5, 0, 0);
  component.rotation.z = Math.PI / 2;
  const point = new Object3D();
  point.position.set(1, 2, 3);

  const cmd = new PasteCmd(editorFor(component), [point]);
  cmd.execute();
  cmd.unexecute();
  cmd.execute();

  point.updateWorldMatrix(true, false);
  const world = point.getWorldPosition(v(0, 0));
  expect(world.distanceTo(v(1, 2, 3))).toBeLessThan(1e-6);
});

test("picking hits the parts of a model", () => {
  const node = container();
  node.updateMatrixWorld();
  const manip = new VertexManip(
    { mesh: () => node, ndc: () => null, camera: null },
    null,
    null,
  );
  manip.raycaster = new Raycaster(v(0.8, 0.8, 1), v(0, 0, -1));
  manip.raycaster.setFromCamera = () => {};

  expect(manip.raycast(0, 0)).toHaveLength(1);
});

test("paths cross the parts of a model", () => {
  const component = new Object3D();
  component.add(container());
  const editor = editorFor(component);

  new DijkstraCmd(editor, [[v(0, 0), v(1, 1)]]).execute();

  expect(ends(editor)).toEqual([v(0, 0), v(1, 1)]);
});

test("paths follow an inline mesh", () => {
  const geometry = new Geometry();
  geometry.vertices.push(v(0, 0), v(1, 0), v(0, 1));
  geometry.faces.push(new Face3(0, 1, 2));
  const mesh = new Mesh(geometry);
  mesh.name = "maxillary";
  const component = new Object3D();
  component.add(mesh);
  const editor = editorFor(component);

  new DijkstraCmd(editor, [[v(1, 0), v(0, 1)]]).execute();

  expect(ends(editor)).toEqual([v(1, 0), v(0, 1)]);
});

test.each([false, true])(
  "the first save of an asset updates the URL (edited: %s)",
  async (edited) => {
    window.history.replaceState(null, "", "?asset=a1");
    let latest = 1;
    const editor = {
      component: {},
      name: { name: "/assets/a1" },
      modified: { modified: true },
      unidraw: {
        latest: () => latest,
        clearHistory: () => {},
        keepModified: () => {},
        catalog: {
          create: () =>
            Promise.resolve().then(() => {
              if (edited) latest = 2;
              return true;
            }),
          name: () => "/plans/abc",
        },
      },
    };

    await new SaveAsCmd(editor).execute();

    expect(window.location.search).toBe("?plan=abc");
  },
);
