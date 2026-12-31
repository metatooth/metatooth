import { ComponentNameVar } from "../src/ComponentNameVar.js";
import { NameVar } from "../src/NameVar.js";
import { StateVar } from "../src/StateVar.js";

describe("ComponentNameVar", () => {
  const component = {};
  let catalog;
  let name;

  beforeEach(() => {
    name = "/plans/1";
    catalog = { name: () => name };
  });

  test("is a NameVar and a StateVar", () => {
    const stateVar = new ComponentNameVar(component, catalog);

    expect(stateVar).toBeInstanceOf(NameVar);
    expect(stateVar).toBeInstanceOf(StateVar);
    expect(stateVar.isComponentNameVar).toBe(true);
  });

  test("takes its type and name on construction", () => {
    const stateVar = new ComponentNameVar(component, catalog);

    expect(stateVar.type).toBe("ComponentNameVar");
    expect(stateVar.name).toBe("/plans/1");
  });

  test("updateName follows the catalog", () => {
    const stateVar = new ComponentNameVar(component, catalog);

    name = "/plans/2";
    stateVar.updateName();

    expect(stateVar.name).toBe("/plans/2");
  });

  test("updateName gives null without a component", () => {
    const stateVar = new ComponentNameVar(null, catalog);

    stateVar.updateName();

    expect(stateVar.name).toBeNull();
  });
});
