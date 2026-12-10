import test from "node:test"; import assert from "node:assert/strict"; import {quests,validateQuest} from "./quests.js";
test("portal", async () =>{assert.equal(await validateQuest(quests[0],"let energy = 100;"),true);assert.equal(await validateQuest(quests[0],"let energy = 10;"),false)});
test("library", async () =>assert.equal(await validateQuest(quests[1],'const spell = "свет";'),true));
test("forest", async () =>assert.equal(await validateQuest(quests[3],"if (hasKey) { openGate(); }"),true));
test("arbitrary code rejected", async () =>assert.equal(await validateQuest(quests[0],"let energy = 100; alert(1);"),false));
test("engine checks outcomes and leaves browser APIs outside the guest", async () => {
  const reasoned = "const energy = typeof fetch + typeof document + typeof localStorage === 'undefinedundefinedundefined' ? 4 * 25 : 0"
  assert.equal(await validateQuest(quests[0], reasoned), true)
  assert.equal(await validateQuest(quests[0], "const energy = 100; while (true) {}"), false)
  assert.equal(await validateQuest(quests[0], "const energy = 4 * 25"), true)
})
test("equivalent JavaScript spellings are accepted", async () => {
  for (const code of [
    'const energy = 100',
    'let energy = 100; // энергия портала',
    'let energy = 50 + 50',
    'var energy = 100',
    'const energy = 100; /* комментарий */',
  ]) assert.equal(await validateQuest(quests[0], code), true, code)
  for (const code of [
    "const spell = 'свет'",
    'let spell = `свет`;',
    'const spell = "све" + "т"',
    'const spell = "свёт";',
    '// книга\nconst spell = "свет"',
  ]) assert.equal(await validateQuest(quests[1], code), true, code)
  assert.equal(await validateQuest(quests[2], 'let steps = 2 + 3;'), true)
  assert.equal(await validateQuest(quests[3], 'if (hasKey) openGate();'), true)
  assert.equal(await validateQuest(quests[3], 'if (hasKey) { openGate() }'), true)
})
test("wrong outcomes and missing constructs are rejected", async () => {
  assert.equal(await validateQuest(quests[0], 'energy = 100'), false)
  assert.equal(await validateQuest(quests[0], 'const power = 100'), false)
  assert.equal(await validateQuest(quests[1], 'const spell = "тьма"'), false)
  assert.equal(await validateQuest(quests[2], 'const steps = "5"'), false)
  assert.equal(await validateQuest(quests[3], 'if (true) { openGate(); }'), false)
  assert.equal(await validateQuest(quests[3], 'openGate();'), false)
  assert.equal(await validateQuest(quests[3], 'if (!hasKey) { openGate(); }'), false)
  assert.equal(await validateQuest(null, 'let energy = 100'), false)
})
test("runaway programs are stopped instead of freezing the game", async () => {
  const started = performance.now()
  for (const code of [
    'const energy = 100; while (true) {}',
    'const energy = 100; for (;;) {}',
    'const energy = 100; while (true) { 1 + 1 }',
  ]) assert.equal(await validateQuest(quests[0], code), false, code)
  assert.ok(performance.now() - started < 12000, 'checks must time out')
})
test("the guest cannot reach browser storage or the network", async () => {
  for (const code of [
    'const energy = 100; fetch("https://example.com")',
    'const energy = 100; localStorage.setItem("x", "1")',
    'const energy = JSON.parse(\'{"x":1}\') ? 100 : 0; document.title',
  ]) assert.equal(await validateQuest(quests[0], code), false, code)
})
