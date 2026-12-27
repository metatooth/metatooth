import { saveSnapshot } from "../src/commands/saveSnapshot.js";

const makeEditor = () => {
  const editor = {
    component: {},
    modified: { modified: true },
    top: "first edit",
  };
  editor.unidraw = {
    latest: () => editor.top,
    clearHistory: jest.fn(),
    keepModified: jest.fn(),
  };
  return editor;
};

describe("saveSnapshot", () => {
  test("marks the plan clean after a save", async () => {
    const editor = makeEditor();

    await saveSnapshot(editor, () => Promise.resolve(true));

    expect(editor.modified.modified).toBe(false);
    expect(editor.unidraw.clearHistory).toHaveBeenCalled();
    expect(editor.saving).toBe(false);
  });

  test("stays modified if edited while saving", async () => {
    const editor = makeEditor();

    const result = await saveSnapshot(editor, () => {
      return Promise.resolve().then(() => {
        editor.top = "second edit";
        return true;
      });
    });

    expect(result).toEqual({ ok: true, current: false });
    expect(editor.modified.modified).toBe(true);
    expect(editor.unidraw.clearHistory).not.toHaveBeenCalled();
    expect(editor.unidraw.keepModified).toHaveBeenCalled();
  });

  test("reports a failed request", async () => {
    jest.spyOn(console, "error").mockImplementation(() => {});
    const editor = makeEditor();

    await saveSnapshot(editor, () => Promise.reject(new Error("500")));

    expect(editor.saveError).toMatch("not saved");
    expect(editor.modified.modified).toBe(true);
  });
});
