import { Vector3 } from "three";

import { VertexManip } from "../src/manipulators/VertexManip.js";
import { GrowingMultiLine } from "../src/rubberbands/GrowingMultiLine.js";
import { GrowingVertices } from "../src/rubberbands/GrowingVertices.js";
import { RubberRuler } from "../src/rubberbands/RubberRuler.js";

describe("canvas input", () => {
  test.each([GrowingVertices, GrowingMultiLine])(
    "tracking the pointer adds no geometry",
    (Rubberband) => {
      const rubberband = new Rubberband();
      rubberband.addVertex(new Vector3(0, 0, 0));
      rubberband.addVertex(new Vector3(1, 0, 0));
      const count = rubberband.children.length;

      rubberband.track(new Vector3(2, 0, 0));
      rubberband.track(new Vector3(3, 0, 0));

      expect(rubberband.children.length).toBe(count);
    },
  );

  test("the ruler keeps one material and texture", () => {
    jest
      .spyOn(HTMLCanvasElement.prototype, "getContext")
      .mockReturnValue(
        Object.fromEntries(
          ["beginPath", "arc", "closePath", "fill", "fillText"].map((name) => [
            name,
            () => {},
          ]),
        ),
      );
    const viewer = { controls: { zoom0: 1 } };
    const ruler = new RubberRuler(viewer, new Vector3(), new Vector3());
    const material = ruler.sprite.material;

    ruler.track(new Vector3(1, 0, 0));
    ruler.track(new Vector3(2, 0, 0));

    expect(ruler.sprite.material).toBe(material);
    jest.restoreAllMocks();
  });

  test("raycast uses its arguments and tolerates a missing mesh", () => {
    const viewer = { mesh: () => ({}), ndc: jest.fn(), camera: {} };
    const manip = new VertexManip(viewer, new GrowingVertices(), {});
    manip.raycaster = {
      setFromCamera: () => {},
      intersectObject: () => ["hit"],
    };

    expect(manip.raycast(3, 4)).toEqual(["hit"]);
    expect(viewer.ndc).toHaveBeenCalledWith(3, 4);

    viewer.mesh = () => undefined;
    expect(manip.raycast(3, 4)).toEqual([]);
  });
});
