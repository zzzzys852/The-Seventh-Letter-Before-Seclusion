import { CHOICES, ENDINGS, EVIDENCE, SCENES } from './StoryContent';
import {
  Choice, ChoiceOption, ChoiceResult, CustodyStatus, EndingId, Evidence, EvidenceId, NodeId, StoryEnding, StoryNode,
  StoryState
} from './StoryTypes';

export class StoryEngine {
  static readonly SCHEMA_VERSION: number = 1;

  createState(): StoryState {
    return {
      schemaVersion: StoryEngine.SCHEMA_VERSION,
      nodeId: NodeId.Intake,
      evidenceIds: [],
      trust: 1,
      custody: CustodyStatus.Pending,
      firstFatalChoiceId: null,
      history: [],
      endingId: null
    };
  }

  getScene(state: StoryState): StoryNode {
    return SCENES.find((node: StoryNode) => node.id === state.nodeId) ?? SCENES[0];
  }

  getEvidence(id: EvidenceId): Evidence | undefined {
    return EVIDENCE.find((evidence: Evidence) => evidence.id === id);
  }

  getEnding(id: EndingId | null): StoryEnding | undefined {
    return ENDINGS.find((ending: StoryEnding) => ending.id === id);
  }

  getChoice(id: string): Choice | undefined {
    return CHOICES.find((choice: Choice) => choice.id === id);
  }

  getInvestigableEvidence(state: StoryState): Evidence[] {
    if (state.endingId !== null) {
      return [];
    }
    const scene = this.getScene(state);
    return EVIDENCE.filter((evidence: Evidence) => scene.evidenceIds.includes(evidence.id) &&
      (evidence.id !== EvidenceId.Original || state.custody === CustodyStatus.Sealed));
  }

  getCollectedEvidence(state: StoryState): Evidence[] {
    const collected: Evidence[] = [];
    for (const id of state.evidenceIds) {
      const evidence = this.getEvidence(id);
      if (evidence !== undefined) {
        collected.push(evidence);
      }
    }
    return collected;
  }

  getSceneDetail(state: StoryState): string {
    if (state.nodeId === NodeId.Archive || state.nodeId === NodeId.Witness) {
      const photoIndex = state.evidenceIds.indexOf(EvidenceId.Photo);
      const receiptIndex = state.evidenceIds.indexOf(EvidenceId.Receipt);
      if (photoIndex >= 0 && (receiptIndex < 0 || photoIndex < receiptIndex)) {
        return '你先看到的是三个被裁去的人。按回执上的手写索引，或许能找到是谁动了展签。';
      }
      if (receiptIndex >= 0) {
        return '你先看见代交栏的签名。档案柜的原始底片可以告诉你，许岚究竟站在什么位置。';
      }
    }
    if (state.nodeId === NodeId.Custody) {
      return state.trust === 0 ? '筹展群连续跳出三条相同的回复：“等最后一个人签字。”' :
        '设备间的旧录音还留在证物袋里。三下敲击之后，陈闻说出了三个名字。';
    }
    if (state.nodeId === NodeId.Decision) {
      return state.custody === CustodyStatus.Sealed ? '双签回执已经入档。你可以查阅封存的旧稿影印件。' :
        '独立封存柜没有收到原件。你打开复核单，发现馆长送来的版本只改了一处姓名。';
    }
    return '';
  }

  getAvailableChoices(state: StoryState): ChoiceOption[] {
    return CHOICES.filter((choice: Choice) => choice.from === state.nodeId).map((choice: Choice): ChoiceOption => {
      const lockedReason = this.getLockReason(state, choice);
      return { choice, enabled: lockedReason.length === 0, lockedReason };
    });
  }

  applyChoice(state: StoryState, choiceId: string): ChoiceResult {
    const choice = this.getChoice(choiceId);
    if (!choice || state.nodeId !== choice.from) {
      return this.reject(state, '当前章节没有这一项操作。');
    }
    const lockedReason = this.getLockReason(state, choice);
    if (lockedReason.length > 0) {
      return this.reject(state, lockedReason);
    }
    const evidenceIds = state.evidenceIds.slice();
    if (choice.grants !== undefined && !evidenceIds.includes(choice.grants)) {
      evidenceIds.push(choice.grants);
    }
    const next: StoryState = {
      schemaVersion: StoryEngine.SCHEMA_VERSION,
      nodeId: choice.next,
      evidenceIds,
      trust: choice.nextTrust ?? state.trust,
      custody: choice.nextCustody ?? state.custody,
      firstFatalChoiceId: state.firstFatalChoiceId ?? (choice.fatal ? choice.id : null),
      history: state.history.concat([choice.id]),
      endingId: choice.ending ?? null
    };
    return { accepted: true, state: next, feedback: '选择已写入档案。' };
  }

  collectEvidence(state: StoryState, id: EvidenceId): ChoiceResult {
    if (state.evidenceIds.includes(id)) {
      return this.reject(state, '这项线索已登记。');
    }
    if (!this.getInvestigableEvidence(state).some((evidence: Evidence) => evidence.id === id)) {
      return this.reject(state, '当前章节无法登记这项线索。');
    }
    const next: StoryState = {
      schemaVersion: state.schemaVersion,
      nodeId: state.nodeId,
      evidenceIds: state.evidenceIds.concat([id]),
      trust: state.trust,
      custody: state.custody,
      firstFatalChoiceId: state.firstFatalChoiceId,
      history: state.history.concat([this.evidenceEvent(id)]),
      endingId: state.endingId
    };
    return { accepted: true, state: next, feedback: '线索已登记，可在线索册复查。' };
  }

  restoreProgress(raw: string): StoryState | null {
    if (raw.length > 8192) {
      return null;
    }
    try {
      const saved = JSON.parse(raw) as StoryState | null;
      if (!saved || saved.schemaVersion !== StoryEngine.SCHEMA_VERSION ||
        !Array.isArray(saved.history) || saved.history.length > CHOICES.length + EVIDENCE.length ||
        !Array.isArray(saved.evidenceIds)) {
        return null;
      }
      let state = this.createState();
      for (const eventId of saved.history) {
        if (typeof eventId !== 'string') {
          return null;
        }
        const evidence = EVIDENCE.find((entry: Evidence) => this.evidenceEvent(entry.id) === eventId);
        const result = evidence ? this.collectEvidence(state, evidence.id) : this.applyChoice(state, eventId);
        if (!result.accepted) {
          return null;
        }
        state = result.state;
      }
      if (saved.nodeId !== state.nodeId || saved.trust !== state.trust || saved.custody !== state.custody ||
        saved.endingId !== state.endingId || saved.firstFatalChoiceId !== state.firstFatalChoiceId ||
        saved.evidenceIds.length !== state.evidenceIds.length ||
        !state.evidenceIds.every((id: EvidenceId, index: number) => saved.evidenceIds[index] === id)) {
        return null;
      }
      return state;
    } catch (_) {
      return null;
    }
  }

  private getLockReason(state: StoryState, choice: Choice): string {
    if (choice.requiresCleanPath && state.firstFatalChoiceId !== null) {
      return '已提交的交接记录使完整复核无法成立。';
    }
    if (choice.custody !== undefined && state.custody !== choice.custody) {
      return '先完成原件的独立封存。';
    }
    if (choice.trust !== undefined && state.trust !== choice.trust) {
      return choice.trust === 0 ? '馆方尚未提出个人归责方案。' : '需要陈闻确认原始档案。';
    }
    const missing = (choice.requires ?? []).filter((id: EvidenceId) => !state.evidenceIds.includes(id))
      .map((id: EvidenceId) => this.getEvidence(id)?.title ?? '');
    if (missing.length > 0) {
      return '还需登记' + missing.join('、') + '。';
    }
    return '';
  }

  private evidenceEvent(id: EvidenceId): string {
    return 'evidence:' + id;
  }

  private reject(state: StoryState, feedback: string): ChoiceResult {
    return { accepted: false, state, feedback };
  }
}
