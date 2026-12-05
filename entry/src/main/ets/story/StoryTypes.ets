export enum NodeId {
  Intake = 'intake',
  Archive = 'archive',
  Witness = 'witness',
  Custody = 'custody',
  Decision = 'decision',
  Ending = 'ending'
}

export enum EvidenceId {
  Envelope = 'envelope',
  Photo = 'photo',
  Receipt = 'receipt',
  Testimony = 'testimony',
  Transfer = 'transfer',
  Original = 'original'
}

export enum CustodyStatus {
  Pending = 'pending',
  Sealed = 'sealed',
  HandedOver = 'handed-over'
}

export enum EndingId {
  FullNames = 'full-names',
  Portrait = 'portrait',
  Scapegoat = 'scapegoat',
  EighthLetter = 'eighth-letter'
}

export interface Evidence {
  id: EvidenceId;
  reference: string;
  title: string;
  source: string;
  excerpt: string;
  description: string;
  audio?: string;
}

export interface StoryNode {
  id: NodeId;
  chapter: string;
  title: string;
  text: string;
  evidenceIds: EvidenceId[];
  audio?: string;
}

export interface StoryEnding {
  id: EndingId;
  type: string;
  title: string;
  body: string;
  finalLine: string;
  audio?: string;
}

export interface StoryState {
  schemaVersion: number;
  nodeId: NodeId;
  evidenceIds: EvidenceId[];
  trust: number;
  custody: CustodyStatus;
  firstFatalChoiceId: string | null;
  history: string[];
  endingId: EndingId | null;
}

export interface Choice {
  id: string;
  from: NodeId;
  title: string;
  description: string;
  consequence: string;
  next: NodeId;
  requires?: EvidenceId[];
  trust?: number;
  nextTrust?: number;
  custody?: CustodyStatus;
  nextCustody?: CustodyStatus;
  grants?: EvidenceId;
  requiresCleanPath?: boolean;
  fatal?: boolean;
  ending?: EndingId;
}

export interface ChoiceOption {
  choice: Choice;
  enabled: boolean;
  lockedReason: string;
}

export interface ChoiceResult {
  accepted: boolean;
  state: StoryState;
  feedback: string;
}
