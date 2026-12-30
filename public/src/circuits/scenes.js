// Where each proved circuit sits on the page, what its switches are, and what they are called.
// The circuits themselves come from Lean (nets.js). Nothing here can change what they answer.
//   at        y of each cell, in the netlist's order
//   columns   x of each column of parts; a part's column is its depth in the circuit
//   clear     where the switches' names end, so that no wire turns through one
//   shift     a cell drawn further right than its depth, to keep parts of a kind together
//   ports     a drawn order of a part's inputs, where the netlist's order would tangle
//   presumed  a cell that speaks from a cited default, not from evidence: drawn dashed
//   groups    the switches: one evidence choice, one status, or a plain on and off
import NETS from './nets.js';

const evidence = (label, k) => ({ label, kind: 'evidence', cells: [k, k + 1], names: ['For', 'Against'] });
const premiseStatus = (label, k) => ({ label, kind: 'status', cells: [0, 1, 2, 3, 4].map(i => i + k), names: ['Permit', 'Deny', 'Conflict', 'Unresolved', 'Out of scope'] });
const toggle = (label, k) => ({ label, kind: 'toggle', cells: [k], names: [] });
const OPEN = { lampLabels: ['gate|Open'], offLabels: ['gate|Shut'] };

const LAYOUT = {
  premise: {
    size: [460, 344], columns: [12, 112, 236], clear: 74, shift: { 8: 2 }, lampX: 309,
    at: [64, 128, 256, 32, 192, 320, 96, 160, 224, 288], lampY: [96, 160, 224, 288, 32],
    groups: [toggle('Scope', 0), toggle('For', 1), toggle('Against', 2)],
    lampLabels: ['Permit', 'Deny', 'Conflict', 'Unresolved', 'Out of scope'], start: '110',
  },
  verdict: {
    size: [652, 344], columns: [12, 262, 328, 440], clear: 154, lampX: 508,
    at: [156, 72, 100, 128, 44, 328, 244, 272, 300, 216, 314, 114, 186, 256, 58, 84, 140, 220, 107, 172, 235],
    lampY: [314, 107, 172, 235, 58],
    ports: { 18: [15, 11], 19: [15, 16, 12], 20: [15, 16, 17, 13] },
    groups: [premiseStatus('First premise', 0), premiseStatus('Second premise', 5)],
    lampLabels: ['Permit', 'Deny', 'Conflict', 'Unresolved', 'Out of scope'], start: '1000000010',
  },
  'gate-2-1': {
    size: [460, 336], columns: [12, 94, 148, 212, 330], clear: 70, lampX: 404, lampY: [150],
    at: [44, 70, 136, 162, 228, 254, 70, 162, 228, 295, 288, 268, 150], presumed: 10,
    groups: [evidence('Condition', 0), evidence('Condition', 2), evidence('Impediment', 4)], ...OPEN, start: '101000',
  },
  'gate-2-0': {
    size: [460, 184], columns: [12, 94, 330], clear: 70, lampX: 404, lampY: [103],
    at: [44, 70, 136, 162, 70, 162, 103],
    groups: [evidence('Condition', 0), evidence('Condition', 2)], ...OPEN, start: '1010',
  },
  'gate-1-1': {
    size: [460, 244], columns: [12, 94, 148, 212, 330], clear: 70, lampX: 404, lampY: [103],
    at: [44, 70, 136, 162, 70, 136, 203, 196, 176, 103], presumed: 7,
    groups: [evidence('Condition', 0), evidence('Impediment', 2)], ...OPEN, start: '1000',
  },
  presumption: {
    size: [460, 200], columns: [12, 94, 148, 226, 314], clear: 70, lampX: 388, lampY: [70],
    at: [44, 70, 170, 44, 124, 124, 97, 70], presumed: 5,
    groups: [evidence('Impediment', 0), { ...toggle('Maxim 11 is cited', 2), below: true }],
    lampLabels: ['Absent'], offLabels: ['Not cleared'], start: '001',
  },
  pooling: {
    size: [460, 184], columns: [12, 230], clear: 154, lampX: 318, lampY: [90, 150],
    at: [44, 70, 136, 162, 90, 150],
    groups: [evidence('First agent', 0), evidence('Second agent', 2)], lampLabels: ['For', 'Against'], start: '1001',
  },
  delegation: {
    size: [460, 190], columns: [12, 176, 250], clear: 140, lampX: 332, lampY: [44, 93, 149],
    at: [44, 100, 156, 93, 149],
    groups: [toggle('First grant', 0), toggle('Second grant', 1), toggle('Third grant', 2)],
    lampLabels: ['1 may act', '2 may act', '3 may act'], start: '110',
  },
};

export const SCENES = Object.fromEntries(NETS.map(net => [net.id, { ...net, ...LAYOUT[net.id] }]));
