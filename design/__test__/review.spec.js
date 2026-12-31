import { Object3D, Vector3 } from "three";
import { STLLoader } from "three/examples/jsm/loaders/STLLoader.js";

import { MinQueue } from "../src/MinQueue.js";
import { SaveCmd } from "../src/commands/SaveCmd.js";
import { JSONLoader } from "../src/loaders/JSONLoader.js";
import { ScribbleVertexManip } from "../src/manipulators/ScribbleVertexManip.js";
import { GrowingVertices } from "../src/rubberbands/GrowingVertices.js";

const transformation = new Object3D().matrix.elements;

afterEach(() => jest.restoreAllMocks());

test("the queue pops in priority order", () => {
  const queue = new MinQueue();
  const values = Array.from({ length: 100 }, (_, i) => (i * 37) % 50);
  values.forEach((value) => queue.push(value, value));

  const popped = values.map(() => queue.pop().value);

  expect(popped).toEqual([...values].sort((a, b) => a - b));
  expect(queue.pop()).toBeUndefined();
});

test.each([
  [true, 1],
  [false, 0],
])("saving a writable=%s name calls save %i times", async (writable, saves) => {
  const catalog = {
    writable: () => Promise.resolve(writable),
    save: jest.fn(() => Promise.resolve(true)),
    create: jest.fn(() => Promise.resolve(false)),
  };
  const editor = {
    component: {},
    name: { name: "/plans/ab12" },
    modified: { modified: true },
    unidraw: { catalog, latest: () => null, clearHistory: () => {} },
  };

  await new SaveCmd(editor).execute();

  expect(catalog.save).toHaveBeenCalledTimes(saves);
  expect(catalog.create).toHaveBeenCalledTimes(1 - saves);
});

test("fetches only the STL references that nodes use, once each", async () => {
  const load = jest
    .spyOn(STLLoader.prototype, "load")
    .mockImplementation((url, onLoad) => onLoad({}));
  const node = { transformation, meshrefs: [0] };

  await new JSONLoader().parse({
    meshrefs: [{ url: "used.stl" }, { url: "unused.stl" }],
    rootnode: { transformation, children: [node, node] },
  });

  expect(load.mock.calls.map(([url]) => url)).toEqual(["used.stl"]);
});

test("loads nested faces, keeping each mesh's type and material", async () => {
  const vertices = [0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0];
  const color = (value) => ({ properties: [{ key: "?clr.diffuse", value }] });

  const scene = await new JSONLoader().parse({
    meshes: [
      {
        primitivetypes: 4,
        materialindex: 0,
        vertices,
        faces: [
          [0, 1, 2],
          [0, 1, 2, 3],
        ],
      },
      { primitivetypes: 2, materialindex: 1, vertices, faces: [] },
    ],
    materials: [color([1, 0, 0]), color([0, 1, 0])],
    rootnode: { transformation, meshes: [0, 1] },
  });

  const [mesh, line] = scene.children;
  expect(mesh.geometry.faces.map((f) => [f.a, f.b, f.c])).toEqual([
    [0, 1, 2],
    [0, 1, 2],
    [0, 2, 3],
  ]);
  expect(mesh.material.color.getHex()).toBe(0xff0000);
  expect(line.isLine).toBe(true);
  expect(line.material.color.getHex()).toBe(0x00ff00);
});

test("a stroke samples the first move and the release, once each", () => {
  const viewer = {
    controls: { saveState: () => {} },
    scene: new Object3D(),
    unproject: () => null,
  };
  const rubberband = new GrowingVertices();
  rubberband.track = () => {};
  const manip = new ScribbleVertexManip(viewer, rubberband, {});
  manip.raycast = (x) => [{ point: new Vector3(x, 0, 0) }];
  const event = (type, clientX) => ({ type, clientX, clientY: 0 });

  manip.grasp(event("pointerdown", 0));
  manip.manipulating(event("pointermove", 1));
  manip.manipulating(event("pointermove", 1));
  manip.manipulating(event("pointerup", 2));

  expect(rubberband.vertices.map((v) => v.x)).toEqual([0, 1, 2]);
});
