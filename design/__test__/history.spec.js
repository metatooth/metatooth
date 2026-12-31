import { History } from "../src/History.js";
import { DirtyCmd } from "../src/commands/DirtyCmd.js";
import { MacroCmd } from "../src/commands/MacroCmd.js";
import { PasteCmd } from "../src/commands/PasteCmd.js";

describe("History", () => {
  test("drops the oldest command once full", () => {
    const history = new History();
    [1, 2, 3].forEach((command) => history.push(command, 2));

    expect(history.past).toEqual([3, 2]);
    expect(history.latest()).toBe(3);
  });

  test("clears both stacks", () => {
    const history = new History();
    history.push(1, 10);
    history.future.push(2);
    history.clear();

    expect(history.past).toEqual([]);
    expect(history.future).toEqual([]);
  });

  test("keepModified stops undo from marking the plan clean", () => {
    const editor = { modified: { modified: true }, removeObjects: () => {} };
    const history = new History();
    history.push(
      new MacroCmd(editor, new PasteCmd(editor, [{}]), new DirtyCmd(editor)),
      10,
    );

    history.keepModified();
    history.latest().unexecute();

    expect(editor.modified.modified).toBe(true);
  });
});
