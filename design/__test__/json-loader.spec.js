import { BufferAttribute } from "three";
import { BufferGeometry } from "three";
import { Mesh } from "three";
import { MeshStandardMaterial } from "three";
import { Object3D } from "three";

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
