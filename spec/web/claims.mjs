// Editorial selection only. Statements come from the marked English HTML.
// The revision pins the Lean sources, not the generated pages or a CI result.
export const revision = '6423ca15ce88eea9797af243a3bd7d531ba6bb7d';
export const modules = {
  ContextAlgebra: 'da908d3ca62f83e98a169ba938f3d7198fed1dd5574ef1dabfffafca48853222',
  CrossCircle: '2617a23512c0ebba7c590e48502ff69fd8ac29906e6550993b879d952de6af25',
  CrossCircleProgress: '8ce391ee1a384a5dcfdb7b319e00bc09c041f8ab61a60d43a6391c193039dcb7',
  ObjectiveIntake: '7cfde731d29ae9faf860e0b5dff0a576a4b2010fde5c9f4d64642dabd8cf0076',
  HanbaliCwFScopedDuties: '3ce89684f33189c896ff56f43781fbaf3d9afcfeb081619a57b0e0a086d5679d',
};

const algebra = (...theorems) => ({
  module: 'ContextAlgebra', theorems, scope: 'Context algebra model with fixed requirements, scope and admitted reports.',
});

export const selection = {
  context: algebra('same_reports_same_answer'),
  evidence: algebra('support_congr', 'repetition_adds_nothing'),
  authority: algebra('authority_narrows'),
  gate: algebra('gate_open_iff'),
  verdict: algebra('silence_is_not_permission', 'silence_needs_defaults'),
  carrying: algebra('descends_iff'),
  agreement: algebra('agree_iff_no_clash'),
  summary: algebra('descends_iff'),
  progress: {
    module: 'CrossCircleProgress', theorems: ['Schedule.eventual_disposition'],
    scope: 'Synthetic cross-circle schedule with fair service. Referral counts as disposition.',
  },
  guard: {
    module: 'ObjectiveIntake', theorems: ['Guard.resolve_rename'],
    scope: 'Objective intake model, renaming atoms of a conjunctive guard.',
    sentence: 'Substitution preserves',
  },
  release: {
    module: 'HanbaliCwFScopedDuties', theorems: ['individual_release_has_direct_evidence'],
    scope: 'Individual mode of the scoped duty model. Release requires a direct performance for that bearer.',
    sentence: 'In individual mode',
  },
  disclosure: {
    module: 'CrossCircle', theorems: ['authorization_requires_summary'],
    scope: 'Circle B in the synthetic cross-circle pilot, with a summary-only grant.',
    sentence: 'The full report',
  },
};
