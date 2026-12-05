import { Choice, CustodyStatus, EndingId, Evidence, EvidenceId, NodeId, StoryEnding, StoryNode } from './StoryTypes';

export const BROADCAST = 'closing_broadcast.wav';
export const RECORDING = 'exhibit_recording.wav';
const RESPONSIBILITY = 'responsibility_recording.wav';

export const EVIDENCE: Evidence[] = [
  {
    id: EvidenceId.Envelope, reference: '档案 01', title: '有夹层的封套', source: '交接台 · 七号封套',
    excerpt: '交接件数：七。第七件：馆庆纪念稿。\n〔封套内侧还有一份折起的旧稿。〕',
    description: '两份稿纸的边角吻合。外面的那份簇新，夹层里的那份压着一道旧折痕。许岚发来消息：“沿用清单，登记上面那份就行。”'
  },
  {
    id: EvidenceId.Photo, reference: '档案 02', title: '被裁去的合影', source: '档案柜 · 布展底片',
    excerpt: '原图背面：周棠拟稿，许岚整理。\n录音整理：林知、沈宁、孟禾。',
    description: '展出的照片裁去了三个人。你在底片上看见他们捧着存档盒，站在展柜左侧。那个位置如今正好够再站进一个人。'
  },
  {
    id: EvidenceId.Receipt, reference: '档案 03', title: '捐赠回执', source: '档案柜 · 签收联',
    excerpt: '代交人：许岚。\n撰稿人：见原件。\n交接字段：签收。',
    description: '电子目录把“代交人”录进了“作者”。回执背面还有一行陈闻的铅笔字：“更换展签时，不必再拍原件。”'
  },
  {
    id: EvidenceId.Testimony, reference: '档案 04', title: '馆员证词', source: '设备间 · 陈闻私下说明',
    excerpt: '〔三下敲击〕\n“林知、沈宁、孟禾。录音整理，三位。”',
    description: '陈闻承认自己改过目录。那三声来自空展柜旁的旧导览机，布展录音一直在循环。陈闻说：“周棠也签了。删掉三个名字，他才有机会把信放进展览。”',
    audio: RECORDING
  },
  {
    id: EvidenceId.Transfer, reference: '档案 05', title: '明早的复核单', source: '交接台 · 版本流转单',
    excerpt: '签收时间：上周三。\n复核日期：明天。\n两处签名来自同一张扫描件。',
    description: '你终于认出终端里的签字。上周你签的是一箱展陈资料，馆方却把它贴到了明天的“作者已复核”一栏。罗岑站在门口：“改成周棠，大家都能走。”'
  },
  {
    id: EvidenceId.Original, reference: '档案 06', title: '真正的第七封信', source: '独立封存 · 原件影印',
    excerpt: '请在展览署名中恢复林知、沈宁和孟禾。\n撰稿：周棠。整理、代交：许岚。',
    description: '这是一封给校史馆的更正说明。周棠同意删名后留下了这份信，要求把三个人的工作还给他们。你可以连同录音、回执和签收记录一起提交复核。'
  }
];

export const SCENES: StoryNode[] = [
  {
    id: NodeId.Intake, chapter: '第一幕', title: '最后一位志愿者',
    text: '21:47。展厅已经清场。广播还在喊最后一位志愿者去签名。空展柜旁传来三下敲击。\n\n交接台的终端亮着。明早的复核单上，已经有了你的名字。',
    evidenceIds: [EvidenceId.Envelope], audio: BROADCAST
  },
  {
    id: NodeId.Archive, chapter: '第二幕', title: '照片少了三个人',
    text: '电子目录已把许岚列为第七封信的作者。档案柜里有一张布展底片和一份原始签收联。提交预审后，系统会保留这一版署名。',
    evidenceIds: [EvidenceId.Photo, EvidenceId.Receipt]
  },
  {
    id: NodeId.Witness, chapter: '第三幕', title: '谁在等你签字',
    text: '陈闻在设备间留了一盏灯。他隔门说：“只有展签，我没什么可以确认的。把你查到的原始记录给我看。”筹展群里，罗岑正在等你回复。',
    evidenceIds: [EvidenceId.Photo, EvidenceId.Receipt]
  },
  {
    id: NodeId.Custody, chapter: '第四幕', title: '明天的签名',
    text: '走廊尽头只亮着一盏灯。终端上的签字让你觉得眼熟。馆长把手伸向封套，说原件可以交给他，明早之前就会换好展签。',
    evidenceIds: [EvidenceId.Transfer]
  },
  {
    id: NodeId.Decision, chapter: '第五幕', title: '闭馆前的最后一行',
    text: '复核单只差最后一笔。玻璃里映着交接台和你背后的空展柜。你要决定哪些材料会留下，又有谁会在新版本上签字。',
    evidenceIds: [EvidenceId.Transfer, EvidenceId.Original]
  }
];

export const CHOICES: Choice[] = [
  {
    id: 'record-both', from: NodeId.Intake, title: '照实登记两份稿件', description: '保留封套和两份不同的稿件记录。',
    next: NodeId.Archive, requires: [EvidenceId.Envelope],
    consequence: '开箱记录保留了两份稿件，旧稿的来源可以追溯。'
  },
  {
    id: 'record-display', from: NodeId.Intake, title: '按清单登记纪念稿', description: '依照许岚发来的交接清单办理。',
    next: NodeId.Archive, fatal: true,
    consequence: '开箱记录只有纪念稿。馆方后来据此主张旧稿从未入馆。'
  },
  {
    id: 'separate-roles', from: NodeId.Archive, title: '按档案登记各自的分工', description: '将拟稿人、整理者和代交人分开填入预审。',
    next: NodeId.Witness, requires: [EvidenceId.Photo, EvidenceId.Receipt],
    consequence: '原始照片和回执互相印证，代交人和作者各有记录。'
  },
  {
    id: 'approve-label', from: NodeId.Archive, title: '按现有展签提交预审', description: '沿用馆庆展签上已填写的作者信息。',
    next: NodeId.Witness, fatal: true,
    consequence: '预审快照已生成，错误的署名从展签进入了正式流转。'
  },
  {
    id: 'ask-privately', from: NodeId.Witness, title: '带两份档案私下核验', description: '约陈闻到设备间核对原始照片和签收联。',
    next: NodeId.Custody, requires: [EvidenceId.Photo, EvidenceId.Receipt], nextTrust: 2,
    grants: EvidenceId.Testimony, consequence: '陈闻留下证词，你也听清了三下敲击之后的名字。'
  },
  {
    id: 'ask-publicly', from: NodeId.Witness, title: '把线索发到筹展群求证', description: '请所有经手人一起确认，陈闻也在群里。',
    next: NodeId.Custody, nextTrust: 0, fatal: true,
    consequence: '陈闻撤回作证。群里几个人接连回复：“等最后一个人签字。”'
  },
  {
    id: 'seal-original', from: NodeId.Custody, title: '请值班员双签封存', description: '由两人共同签收，再查阅封存影印件。',
    next: NodeId.Decision, nextCustody: CustodyStatus.Sealed,
    consequence: '原件进入封存柜，签收回执和档案影印件仍可复核。'
  },
  {
    id: 'hand-to-director', from: NodeId.Custody, title: '把原件交给馆长处理', description: '接受只更换作者的处理方案，由馆长带走封套。',
    next: NodeId.Decision, nextCustody: CustodyStatus.HandedOver, fatal: true,
    consequence: '馆长带走原件，独立复核失去了可查验的原稿。'
  },
  {
    id: 'independent-review', from: NodeId.Decision, title: '申请独立复核并公开更正', description: '提交全套记录，逐一还原署名与签收经过。',
    next: NodeId.Ending, requires: [EvidenceId.Envelope, EvidenceId.Photo, EvidenceId.Receipt,
      EvidenceId.Testimony, EvidenceId.Transfer, EvidenceId.Original],
    custody: CustodyStatus.Sealed, trust: 2, requiresCleanPath: true, ending: EndingId.FullNames,
    consequence: '更正记录经独立复核，三个被删去的名字重新入档。'
  },
  {
    id: 'sign-statement', from: NodeId.Decision, title: '签署馆方统一声明', description: '配合以现有版本结案，再参加展签更换后的合影。',
    next: NodeId.Ending, fatal: true, ending: EndingId.Portrait,
    consequence: '你在统一声明上签字，成为合影里新加的“复核人”。'
  },
  {
    id: 'accept-scapegoat', from: NodeId.Decision, title: '接受个人归责方案', description: '以陈闻一人承担责任的版本结案。',
    next: NodeId.Ending, trust: 0, fatal: true, ending: EndingId.Scapegoat,
    consequence: '你签认了已拟好的归责声明，陈闻以背责换取留任。'
  },
  {
    id: 'trade-testimony', from: NodeId.Decision, title: '用证词换一个署名位置', description: '交出手中的证词，换取展览贡献名单上的一行。',
    next: NodeId.Ending, requires: [EvidenceId.Testimony], fatal: true, ending: EndingId.EighthLetter,
    consequence: '你用证词换到署名，终端里开始流转以你名义递交的新信。'
  }
];

export const ENDINGS: StoryEnding[] = [
  {
    id: EndingId.FullNames, type: '大圆满结局', title: '全名落款',
    body: '展厅第二天重新开放。罗岑公开更正，陈闻补齐流转，许岚交回错印展签，周棠在复核会上说明自己同意过删名。\n\n林知、沈宁、孟禾获邀回来验收。新的展签把拟稿、整理、代交和复核逐项分开。你那张被套用的签收记录也已澄清。',
    finalLine: '旧导览里缺失的三个名字，终于在白天被完整念了出来。'
  },
  {
    id: EndingId.Portrait, type: '全员恶人结局', title: '标准合影',
    body: '新标签写着周棠的名字。庆功合影拍完以后，罗岑收好免责声明，陈闻合上原始记录，许岚和周棠各留下自己想要的那一栏。你也在声明上签了字。\n\n三个整理员依然没有出现在最终名单里。',
    finalLine: '合影里，你站在原图那三个名字曾经占据的位置。系统把你标为“复核人”。'
  },
  {
    id: EndingId.Scapegoat, type: '全员恶人结局', title: '唯一责任人',
    body: '陈闻以承担全部责任换取留任。罗岑保住展览，许岚保住推荐，周棠保住作者一栏。你签认的是四个人早就商定的声明。\n\n走廊传来三下敲击。隔了一拍，陈闻重新念起他背熟的那句话。',
    finalLine: '“这件事只有我一个人经手。”', audio: RESPONSIBILITY
  },
  {
    id: EndingId.EighthLetter, type: '全员恶人结局', title: '第八封信',
    body: '你交出证词，展览贡献名单多了你的名字。其余四个人各留了一份能约束别人的材料。走到门口，闭馆广播又响起来。\n\n你回到亮着的终端旁，列表里已经有一封新信，作者是你，日期是明天。',
    finalLine: '这一次，连你的说法都有人替你写好了。', audio: BROADCAST
  }
];
