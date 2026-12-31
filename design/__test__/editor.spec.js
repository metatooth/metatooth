import { BoxGeometry, Vector3 } from "three";
import { STLLoader } from "three/examples/jsm/loaders/STLLoader.js";

import { Catalog } from "../src/Catalog.js";
import { Graph } from "../src/Graph.js";
import { poolId } from "../src/api-services/S3.js";
import { RubberRuler } from "../src/rubberbands/RubberRuler.js";

const v = (x, y = 0, z = 0) => new Vector3(x, y, z);

test("opens a single revision by its location", async () => {
  jest
    .spyOn(STLLoader.prototype, "load")
    .mockImplementation((url, onLoad, onProgress, onError) => onError(url));

  await expect(
    new Catalog().parseData({ location: "https://x/r.stl" }),
  ).rejects.toBe("https://x/r.stl");
  jest.restoreAllMocks();
});

test("merges close vertices in neighboring cells", () => {
  const graph = new Graph();
  graph.addVertex(v(1 - 1e-8));
  graph.addVertex(v(1 + 1e-8));
  graph.addVertex(v(2));
  graph.addEdge(v(1 + 1e-8), v(2));

  expect(graph.count).toBe(2);
  expect(graph.adjacency.get(graph.id(v(2)))[0].x).toBe(1 - 1e-8);
});

test("finds the same nearest vertex as a full scan", () => {
  const graph = new Graph();
  const vertices = new BoxGeometry(20, 10, 4, 7, 5, 3).vertices;
  vertices.forEach((u) => graph.addVertex(u));

  for (let i = 0; i < 200; i++) {
    const p = v(Math.sin(i) * 30, Math.cos(i * 3) * 15, Math.sin(i * 7) * 9);
    const best = Math.min(...vertices.map((u) => u.distanceTo(p)));
    expect(graph.nearest(p).distanceTo(p)).toBeCloseTo(best, 10);
  }
});

test.each([
  ["abc", "us-east-1:abc"],
  ["eu-west-1:abc", "eu-west-1:abc"],
])("accepts the pool ID %s", (id, full) => {
  expect(poolId("us-east-1", id)).toBe(full);
});

test("a ruler frees its own resources", () => {
  jest.spyOn(HTMLCanvasElement.prototype, "getContext").mockReturnValue(null);
  const ruler = new RubberRuler({}, null, null);
  const freed = [
    ruler.line.geometry,
    ruler.line.material,
    ruler.sprite.material,
    ruler.texture,
  ].map((resource) => jest.spyOn(resource, "dispose"));

  ruler.dispose();

  freed.forEach((spy) => expect(spy).toHaveBeenCalled());
  jest.restoreAllMocks();
});
