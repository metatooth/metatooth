import { BufferAttribute } from "three";
import { BufferGeometry } from "three";
import { FileLoader } from "three";
import { Line } from "three";
import { LineBasicMaterial } from "three";
import { Mesh } from "three";
import { MeshStandardMaterial } from "three";
import { MeshPhongMaterial } from "three";
import { Object3D } from "three";
import { Points } from "three";
import { PointsMaterial } from "three";
import { Vector3 } from "three";
import { STLLoader } from "three/examples/jsm/loaders/STLLoader.js";

import { JSONExporter } from "../src/exporters/JSONExporter.js";
import { JSONLoader } from "../src/loaders/JSONLoader.js";

describe("JSONLoader", () => {
  test("constructor", () => {
    expect(new JSONLoader()).toEqual(expect.anything());
  });

  test("parse - basic", async () => {
    const comp = new Object3D();

    const geometry = new BufferGeometry();
    const array = new Float32Array([-1, -1, -1, 1, 1, 1, 4, 4, 4]);
    geometry.setAttribute("position", new BufferAttribute(array, 3));

    const meshIn = new Mesh(
      geometry,
      new MeshStandardMaterial({ color: 0x00bbee }),
    );
    meshIn.name = "test_mesh";
    comp.add(meshIn);

    const data = await new Promise((resolve) =>
      new JSONExporter().parse(comp, resolve),
    );
    const scene = await new JSONLoader().parse(data);
    const meshOut = scene.children[0];

    expect(meshOut.name).toEqual(meshIn.name);
    expect(meshOut.material.color.getHex()).toEqual(
      meshIn.material.color.getHex(),
    );
    const vertices = meshOut.geometry.vertices.flatMap((v) => [v.x, v.y, v.z]);
    expect(vertices).toEqual(Array.from(array));
  });
});

const vertices = [new Vector3(0, 0, 0), new Vector3(1, 0, 0)];

const exportJson = (object) =>
  new Promise((resolve) => new JSONExporter().parse(object, resolve));

const stlScene = (refs) => ({
  meshrefs: refs.map((url) => ({ url, materialindex: 0 })),
  materials: [{ properties: [] }],
  rootnode: {
    transformation: new Object3D().matrix.elements,
    meshrefs: refs.map((url, i) => i),
  },
});

describe("JSONLoader round trips", () => {
  afterEach(() => jest.restoreAllMocks());

  test.each([
    ["Points", Points, PointsMaterial],
    ["Line", Line, LineBasicMaterial],
  ])("restores %s annotations", async (type, Primitive, Material) => {
    const comp = new Object3D();
    comp.add(
      new Primitive(
        new BufferGeometry().setFromPoints(vertices),
        new Material({ color: 0x00bbee }),
      ),
    );

    const scene = await new JSONLoader().parse(await exportJson(comp));

    expect(scene.children[0].type).toBe(type);
    expect(scene.children[0].geometry.getAttribute("position").count).toBe(2);
    expect(scene.children[0].material.color.getHex()).toBe(0x00bbee);
  });

  test("keeps shininess", async () => {
    const comp = new Object3D();
    comp.add(
      new Mesh(new BufferGeometry(), new MeshPhongMaterial({ shininess: 40 })),
    );

    const scene = await new JSONLoader().parse(await exportJson(comp));

    expect(scene.children[0].material.shininess).toBe(40);
  });

  test("uses a referenced STL geometry as loaded", async () => {
    const geometry = new BufferGeometry().setFromPoints(vertices);
    jest
      .spyOn(STLLoader.prototype, "load")
      .mockImplementation((url, onLoad) => onLoad(geometry));

    const scene = await new JSONLoader().parse(stlScene(["a.stl"]));

    expect(scene.geometry).toBe(geometry);
    expect(scene.geometry.sourceUrl).toBe("a.stl");
  });

  test("rejects when a referenced STL fails to load", async () => {
    jest
      .spyOn(STLLoader.prototype, "load")
      .mockImplementation((url, onLoad, onProgress, onError) =>
        onError(new Error("404")),
      );

    await expect(
      new JSONLoader().parse(stlScene(["missing.stl"])),
    ).rejects.toThrow("404");
  });

  test.each([
    ["malformed JSON", "{"],
    ["another format", '{"__metadata__":{"format":"other"}}'],
    ["a broken scene", "{}"],
  ])("reports %s to onError", async (label, text) => {
    jest
      .spyOn(FileLoader.prototype, "load")
      .mockImplementation((url, onLoad) => onLoad(text));

    const error = await new Promise((resolve, reject) =>
      new JSONLoader().load("plan.json", reject, undefined, resolve),
    );

    expect(error).toBeInstanceOf(Error);
  });
});
