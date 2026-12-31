import { STLLoader } from "three/examples/jsm/loaders/STLLoader.js";

import { Catalog } from "../src/Catalog.js";
import { HTTP } from "../src/api-services/http-common.js";

const failure = new Error("network");

describe("Catalog", () => {
  afterEach(() => jest.restoreAllMocks());

  test.each(["create", "save"])("%s rejects if the upload fails", (method) => {
    const catalog = new Catalog();
    catalog.exportJson = () => Promise.resolve({});
    catalog.upload = () => Promise.reject(failure);

    return expect(catalog[method]({}, "/plans/1")).rejects.toBe(failure);
  });

  test("retrieve rejects if the request fails", () => {
    jest.spyOn(HTTP, "get").mockRejectedValue(failure);

    return expect(new Catalog().retrieve("/plans/1")).rejects.toBe(failure);
  });

  test("jsonSave is false for a name that cannot be written", async () => {
    const put = jest.spyOn(HTTP, "put");

    await expect(new Catalog().jsonSave({}, "/plans/1")).resolves.toBe(false);
    expect(put).not.toHaveBeenCalled();
  });

  test("jsonSave rejects if writing fails", () => {
    jest.spyOn(HTTP, "put").mockRejectedValue(failure);

    return expect(
      new Catalog().jsonSave({}, "/plans/1/revisions/2"),
    ).rejects.toBe(failure);
  });

  test("parseData finds the extension before a query string", async () => {
    jest
      .spyOn(STLLoader.prototype, "load")
      .mockImplementation((url, onLoad, onProgress, onError) =>
        onError(failure),
      );

    await expect(
      new Catalog().parseData({ url: "https://x/y.stl?sig=a.b#c" }),
    ).rejects.toBe(failure);
  });

  test("parseData rejects a URL without an extension", () =>
    expect(new Catalog().parseData({ url: "https://x.com/y" })).rejects.toThrow(
      "No file extension",
    ));
});
