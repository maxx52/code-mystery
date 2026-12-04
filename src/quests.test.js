import test from "node:test"; import assert from "node:assert/strict"; import {quests,validateQuest} from "./quests.js";
test("portal",()=>{assert.equal(validateQuest(quests[0],"let energy = 100;"),true);assert.equal(validateQuest(quests[0],"let energy = 10;"),false)});
test("library",()=>assert.equal(validateQuest(quests[1],'const spell = "свет";'),true));
test("forest",()=>assert.equal(validateQuest(quests[3],"if (hasKey) { openGate(); }"),true));
test("arbitrary code rejected",()=>assert.equal(validateQuest(quests[0],"let energy = 100; alert(1);"),false));