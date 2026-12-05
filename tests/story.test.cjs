const assert = require('node:assert/strict');
const fs = require('node:fs');
const Module = require('node:module');
const path = require('node:path');
const test = require('node:test');

const sdk = process.env.DEVECO_SDK_HOME;
if (!sdk) throw new Error('请将 DEVECO_SDK_HOME 指向 DevEco Studio 的 sdk 目录。');
const ts = require(path.join(sdk, 'default', 'openharmony', 'ets', 'build-tools',
  'ets-loader', 'node_modules', 'typescript'));

// Transpile the platform-independent ArkTS source in the Node test process.
require.extensions['.ets'] = (module, filename) => {
  const source = fs.readFileSync(filename, 'utf8');
  const code = ts.transpileModule(source, {
    fileName: filename.replace(/\.ets$/, '.ts'),
    compilerOptions: { target: ts.ScriptTarget.ES2020, module: ts.ModuleKind.CommonJS }
  }).outputText;
  module._compile(code, filename);
};

const { StoryEngine } = require('../entry/src/main/ets/story/StoryEngine.ets');
const { CustodyStatus, EndingId, EvidenceId, NodeId } = require('../entry/src/main/ets/story/StoryTypes.ets');

const engine = new StoryEngine();
const collect = (state, evidenceId) => {
  const result = engine.collectEvidence(state, evidenceId);
  assert.equal(result.accepted, true, result.feedback);
  return result.state;
};
const choose = (state, choiceId) => {
  const result = engine.applyChoice(state, choiceId);
  assert.equal(result.accepted, true, result.feedback);
  return result.state;
};
const intake = () => collect(engine.createState(), EvidenceId.Envelope);
const archive = () => choose(intake(), 'record-both');
const withSources = (state) => collect(collect(state, EvidenceId.Photo), EvidenceId.Receipt);
const witness = () => choose(withSources(archive()), 'separate-roles');
const custody = () => collect(choose(witness(), 'ask-privately'), EvidenceId.Transfer);
const decision = () => collect(choose(custody(), 'seal-original'), EvidenceId.Original);

test('正常：完整证据、双签封存和独立复核进入大圆满', () => {
  const ending = choose(decision(), 'independent-review');
  assert.equal(ending.endingId, EndingId.FullNames);
  assert.equal(ending.firstFatalChoiceId, null);
  assert.equal(ending.trust, 2);
  assert.equal(ending.evidenceIds.length, 6);
});

test('边界：一份档案锁定私下核验，G3 补齐后解锁，G2 失误保留', () => {
  let state = choose(collect(archive(), EvidenceId.Photo), 'approve-label');
  assert.match(engine.applyChoice(state, 'ask-privately').feedback, /捐赠回执/);
  state = collect(state, EvidenceId.Receipt);
  assert.equal(choose(state, 'ask-privately').firstFatalChoiceId, 'approve-label');
});

test('异常：无效操作、越关和重复取证保留原状态', () => {
  const state = intake();
  for (const result of [engine.applyChoice(state, 'invalid'), engine.applyChoice(state, 'independent-review'),
    engine.collectEvidence(state, EvidenceId.Envelope), engine.collectEvidence(state, EvidenceId.Original)]) {
    assert.equal(result.accepted, false);
    assert.equal(result.state, state);
  }
  assert.deepEqual(state.history, ['evidence:envelope']);
});

test('照片和回执的登记顺序产生不同的调查提醒', () => {
  const photoFirst = withSources(archive());
  const receiptFirst = collect(collect(archive(), EvidenceId.Receipt), EvidenceId.Photo);
  assert.match(engine.getSceneDetail(photoFirst), /三个被裁去的人/);
  assert.match(engine.getSceneDetail(receiptFirst), /代交栏的签名/);
});

test('G1 失误不会因补齐证据而清除，第二次失误也不会覆盖它', () => {
  const first = choose(intake(), 'record-display');
  const beforeWitness = choose(withSources(first), 'separate-roles');
  const complete = collect(choose(collect(choose(beforeWitness, 'ask-privately'), EvidenceId.Transfer),
    'seal-original'), EvidenceId.Original);
  assert.equal(complete.evidenceIds.length, 6);
  assert.equal(engine.applyChoice(complete, 'independent-review').accepted, false);
  assert.equal(choose(complete, 'sign-statement').firstFatalChoiceId, 'record-display');
});

test('公开求证撤回证词，开放唯一责任人结局', () => {
  const state = choose(choose(witness(), 'ask-publicly'), 'seal-original');
  assert.equal(state.trust, 0);
  assert.equal(state.evidenceIds.includes(EvidenceId.Testimony), false);
  assert.equal(engine.applyChoice(state, 'trade-testimony').accepted, false);
  assert.equal(choose(state, 'accept-scapegoat').endingId, EndingId.Scapegoat);
});

test('交出原件后无法读取原稿，证词仍然能触发第八封信', () => {
  const state = choose(custody(), 'hand-to-director');
  assert.equal(state.custody, CustodyStatus.HandedOver);
  assert.equal(engine.collectEvidence(state, EvidenceId.Original).accepted, false);
  assert.equal(engine.applyChoice(state, 'independent-review').accepted, false);
  assert.equal(choose(state, 'trade-testimony').endingId, EndingId.EighthLetter);
});

test('G5 的馆方声明仍可导致标准合影，并记为首次失误', () => {
  const state = choose(decision(), 'sign-statement');
  assert.equal(state.firstFatalChoiceId, 'sign-statement');
  assert.equal(state.endingId, EndingId.Portrait);
});

test('存档校验保留路线限制，并拒绝损坏或修改过的存档', () => {
  const state = choose(choose(witness(), 'ask-publicly'), 'seal-original');
  const restored = engine.restoreProgress(JSON.stringify(state));
  assert.deepEqual(restored, state);
  assert.equal(restored.nodeId, NodeId.Decision);
  assert.equal(engine.applyChoice(restored, 'independent-review').accepted, false);
  assert.equal(engine.restoreProgress(JSON.stringify({ ...state, firstFatalChoiceId: null })), null);
  assert.equal(engine.restoreProgress(JSON.stringify({ ...state, history: ['unknown'] })), null);
  assert.equal(engine.restoreProgress('{'), null);
});

test('Mock Preferences 写入失败不覆盖旧进度，重试后可恢复新进度', async () => {
  let saved = '';
  let cached = '';
  let failOnce = false;
  const preferences = {
    getPreferences: async () => ({
      get: async () => saved,
      put: async (_, value) => { cached = value; },
      flush: async () => {
        if (failOnce) {
          failOnce = false;
          throw new Error('Mock write failure');
        }
        saved = cached;
      }
    })
  };
  const originalLoad = Module._load;
  let repository;
  try {
    Module._load = (name, parent, isMain) => {
      if (name === '@kit.ArkData') return { preferences };
      if (name === '@kit.PerformanceAnalysisKit') return { hilog: { error() {} } };
      return originalLoad(name, parent, isMain);
    };
    const { ProgressRepository } = require('../entry/src/main/ets/storage/ProgressRepository.ets');
    repository = new ProgressRepository({}, engine);
  } finally {
    Module._load = originalLoad;
  }
  const previous = engine.createState();
  assert.equal(await repository.saveProgress(previous), true);
  const state = intake();
  failOnce = true;
  assert.equal(await repository.saveProgress(state), false);
  assert.deepEqual((await repository.loadProgress()).state, previous);
  assert.equal(await repository.saveProgress(state), true);
  assert.deepEqual((await repository.loadProgress()).state, state);
});

test('遍历决策与取证顺序：所有过程节点可继续，只有干净路线能大圆满', () => {
  const pending = [engine.createState()];
  const seen = new Set();
  const endings = new Set();
  while (pending.length > 0) {
    const state = pending.pop();
    const key = JSON.stringify(state);
    if (seen.has(key)) continue;
    seen.add(key);
    if (state.endingId) {
      endings.add(state.endingId);
      assert.equal(state.endingId === EndingId.FullNames, state.firstFatalChoiceId === null);
      continue;
    }
    const options = engine.getAvailableChoices(state).filter((option) => option.enabled);
    assert.ok(options.length > 0, state.nodeId);
    for (const { choice } of options) pending.push(choose(state, choice.id));
    for (const evidence of engine.getInvestigableEvidence(state)) {
      if (!state.evidenceIds.includes(evidence.id)) pending.push(collect(state, evidence.id));
    }
  }
  assert.equal(endings.size, 4);
});
