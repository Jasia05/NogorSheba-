import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, setDoc, getDoc, updateDoc, deleteDoc, writeBatch, serverTimestamp, arrayUnion, arrayRemove, Bytes, Timestamp } from 'firebase/firestore';
import { readFileSync } from 'fs';

const env = await initializeTestEnvironment({
  projectId: 'demo-nogorsheba',
  firestore: { rules: readFileSync(process.argv[2], 'utf8'), host: '127.0.0.1', port: 8080 },
});
let pass = 0, fail = 0;
async function t(name, fn) {
  try { await fn(); pass++; console.log('  ✓', name); }
  catch (e) { fail++; console.log('  ✗', name, '\n     ', e.message.split('\n')[0]); }
}
const db = (uid) => env.authenticatedContext(uid).firestore();
const report = (uid, extra = {}) => ({
  type: 'severePothole', severity: 4, confidence: 0.8, latitude: 23.79, longitude: 90.41,
  reporterUid: uid, source: 'citizen', status: 'pending', authority: 'dncc',
  confirmationCount: 1, gpsAccuracy: 12, photoHash: '0123456789abcdef', witnessUids: [],
  updatedAt: serverTimestamp(), createdAt: serverTimestamp(), ...extra,
});
async function create(uid, id, extra = {}, { stats = 'auto' } = {}) {
  const d = db(uid);
  const b = writeBatch(d);
  const statsRef = doc(d, 'userStats', uid);
  if (stats === 'auto') {
    const s = await getDoc(statsRef);
    if (!s.exists()) b.set(statsRef, { windowStart: serverTimestamp(), count: 1, lastReportId: id });
    else b.update(statsRef, { count: s.data().count + 1, lastReportId: id });
  }
  b.set(doc(d, 'reports', id), report(uid, extra));
  return b.commit();
}

await env.withSecurityRulesDisabled(async (c) => {
  await setDoc(doc(c.firestore(), 'officers/off1'), { authority: 'dncc', name: 'T' });
});

console.log('Reports + daily limit');
await t('create with stats increment', () => assertSucceeds(create('alice', 'R1')));
await t('create without stats increment denied', () => assertFails(create('alice', 'R2', {}, { stats: 'none' })));
await t('missing photoHash denied', () => assertFails(create('alice', 'R3', { photoHash: null })));
await t('GPS ±80 m denied', () => assertFails(create('alice', 'R4', { gpsAccuracy: 80 })));
await t('pre-filled witnesses denied', () => assertFails(create('alice', 'R5', { witnessUids: ['bob'] })));
for (let i = 2; i <= 10; i++) await create('alice', 'RA' + i);
await t('11th report in 24 h denied', () => assertFails(create('alice', 'RA11')));
await t('cannot reset the window early', async () => {
  const d = db('alice');
  const b = writeBatch(d);
  b.set(doc(d, 'userStats', 'alice'), { windowStart: serverTimestamp(), count: 1, lastReportId: 'RX' });
  b.set(doc(d, 'reports', 'RX'), report('alice'));
  await assertFails(b.commit());
});
await t('window resets after 24 h', async () => {
  await env.withSecurityRulesDisabled(async (c) => {
    await updateDoc(doc(c.firestore(), 'userStats/alice'), { windowStart: Timestamp.fromMillis(Date.now() - 25 * 3600e3) });
  });
  const d = db('alice');
  const b = writeBatch(d);
  b.set(doc(d, 'userStats', 'alice'), { windowStart: serverTimestamp(), count: 1, lastReportId: 'RY' });
  b.set(doc(d, 'reports', 'RY'), report('alice'));
  await assertSucceeds(b.commit());
});
await t('cannot create a report in someone else\'s name', () => assertFails(create('bob', 'RB', { reporterUid: 'alice' })));

console.log('Photos');
const small = Bytes.fromUint8Array(new Uint8Array(1000));
const photo = (uid, extra = {}) => ({ jpeg: small, uid, reportId: 'R1', kind: 'report', createdAt: serverTimestamp(), ...extra });
await t('upload photo', () => assertSucceeds(setDoc(doc(db('alice'), 'photos/R1'), photo('alice'))));
await t('photo > 900 KB denied', () => assertFails(setDoc(doc(db('alice'), 'photos/BIG'),
  photo('alice', { jpeg: Bytes.fromUint8Array(new Uint8Array(921601)) }))));
await t('overwrite photo denied', () => assertFails(setDoc(doc(db('alice'), 'photos/R1'), photo('alice'))));
await t('photo in another uid denied', () => assertFails(setDoc(doc(db('bob'), 'photos/P2'), photo('alice'))));
await t('read photo', () => assertSucceeds(getDoc(doc(db('bob'), 'photos/R1'))));
await t('set photoUrl fsphoto:', () => assertSucceeds(updateDoc(doc(db('alice'), 'reports/R1'),
  { photoUrl: 'fsphoto:R1', updatedAt: serverTimestamp() })));
await t('http photoUrl denied', () => assertFails(updateDoc(doc(db('alice'), 'reports/RA2'),
  { photoUrl: 'https://evil.example/x.jpg', updatedAt: serverTimestamp() })));

console.log('I see it too');
const witness = (id, uid, lat = 23.7905, extra = {}) => {
  const d = db(uid);
  const b = writeBatch(d);
  b.set(doc(d, `reports/${id}/witnesses/${uid}`), { uid, at: serverTimestamp(), deviceAt: 'x',
    latitude: lat, longitude: 90.41, accuracy: 10, ...extra });
  b.update(doc(d, 'reports', id), { witnessUids: arrayUnion(uid), updatedAt: serverTimestamp() });
  return b.commit();
};
await t('another user nearby confirms', () => assertSucceeds(witness('R1', 'bob')));
await t('second confirmation by same user denied', () => assertFails(witness('R1', 'bob')));
await t('self-confirm denied', () => assertFails(witness('RA2', 'alice')));
await t('far away (~1 km) denied', () => assertFails(witness('RA2', 'carol', 23.80)));
await t('weak GPS denied', () => assertFails(witness('RA2', 'carol', 23.79, { accuracy: 80 })));
await t('list update without witness doc denied', () => assertFails(updateDoc(doc(db('dave'), 'reports/RA2'),
  { witnessUids: arrayUnion('dave'), updatedAt: serverTimestamp() })));
await t('adding someone else to the list denied', () => assertFails(updateDoc(doc(db('dave'), 'reports/RA2'),
  { witnessUids: arrayUnion('erin'), updatedAt: serverTimestamp() })));
await t('witness on repaired report denied', async () => {
  await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(), 'reports/RA3'), { status: 'repaired' }));
  await assertFails(witness('RA3', 'carol'));
});
await t('second user can also confirm', () => assertSucceeds(witness('R1', 'carol')));
await t('count is 2', async () => {
  const s = await getDoc(doc(db('bob'), 'reports/R1'));
  if (s.data().witnessUids.length !== 2) throw new Error('got ' + s.data().witnessUids.length);
});

console.log('Repair proof + reporter verdict');
const ev = (k, by = 'x') => ({ k, at: new Date().toISOString(), by });
// সংরক্ষিত ইতিহাসের সাথে নতুন ঘটনা যোগ (অ্যাপ যেমন করে)
const histPlus = async (id, k, by) => {
  let h = [];
  await env.withSecurityRulesDisabled(async (c) => {
    h = (await getDoc(doc(c.firestore(), 'reports', id))).data().history ?? [];
  });
  return [...h, ev(k, by)];
};
const repair = async (id, extra = {}) => updateDoc(doc(db('off1'), 'reports', id), {
  status: 'repaired', resolvedAt: 'x', history: await histPlus(id, 'repaired', 'off1'),
  repairedServerAt: serverTimestamp(), repairPhotoAt: 'x', repairAccuracy: 8,
  repairLatitude: 23.7902, repairLongitude: 90.4101, fixVerdict: null,
  updatedAt: serverTimestamp(), ...extra });
await t('repaired without proof denied', () => assertFails(updateDoc(doc(db('off1'), 'reports/RA5'),
  { status: 'repaired', updatedAt: serverTimestamp() })));
await t('proof photo ~110 m away denied', () => assertFails(repair('RA5', { repairLatitude: 23.791 })));
await t('proof with weak GPS denied', () => assertFails(repair('RA5', { repairAccuracy: 90 })));
await t('repaired with on-site proof', () => assertSucceeds(repair('RA5')));
await t('officer cannot answer for the citizen', () => assertFails(updateDoc(doc(db('off1'), 'reports/RA5'),
  { fixVerdict: 'confirmed', updatedAt: serverTimestamp() })));
await t('history cannot be rewritten', () => assertFails(updateDoc(doc(db('off1'), 'reports/RA5'),
  { history: [], updatedAt: serverTimestamp() })));
const verdict = async (uid, id, v, extra = {}) => updateDoc(doc(db(uid), 'reports', id), {
  fixVerdict: v, fixVerdictAt: 'x', history: await histPlus(id, v, uid), updatedAt: serverTimestamp(), ...extra });
const reopen = (uid, id, n = 1) => verdict(uid, id, 'reopened', { status: 'inProgress', resolvedAt: null,
  reopenCount: n, reopenedAt: 'x', reopenComment: 'still broken' });
await t('someone else cannot confirm the fix', () => assertFails(verdict('bob', 'RA5', 'confirmed')));
await t('reopen count must go up by exactly 1', () => assertFails(reopen('alice', 'RA5', 5)));
await t('reporter reopens ("not fixed")', () => assertSucceeds(reopen('alice', 'RA5')));
await t('reopen photo added', () => assertSucceeds(updateDoc(doc(db('alice'), 'reports/RA5'),
  { reopenPhotoUrl: 'fsphoto:RA5_reopen_1', updatedAt: serverTimestamp() })));
await t('officer repairs again with new proof', () => assertSucceeds(repair('RA5')));
await t('reporter confirms the second repair', () => assertSucceeds(verdict('alice', 'RA5', 'confirmed')));
await t('cannot answer twice', () => assertFails(reopen('alice', 'RA5', 2)));
await t('answer after 7 days denied', async () => {
  await repair('RA6');
  await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(), 'reports/RA6'),
    { repairedServerAt: Timestamp.fromMillis(Date.now() - 8 * 86400e3) }));
  await assertFails(reopen('alice', 'RA6'));
});

console.log('Privacy: re-blur, deletion, anonymisation');
await t('AI-consent must be true/false', () => assertFails(create('erin', 'RE1', { aiTrainingConsent: 'yes' })));
await t('report with AI consent', () => assertSucceeds(create('erin', 'RE2', { aiTrainingConsent: true })));
await t('officer replaces the photo with a re-blurred one', async () => {
  await setDoc(doc(db('off1'), 'photos/R1_v1'), photo('off1', { reportId: 'R1' }));
  await assertSucceeds(updateDoc(doc(db('off1'), 'reports/R1'), { photoUrl: 'fsphoto:R1_v1', updatedAt: serverTimestamp() }));
});
await t('officer photoUrl must be a Firestore photo', () => assertFails(updateDoc(doc(db('off1'), 'reports/R1'),
  { photoUrl: 'https://x/y.jpg', updatedAt: serverTimestamp() })));
await t('officer deletes the old (less blurred) photo', () => assertSucceeds(deleteDoc(doc(db('off1'), 'photos/R1'))));
await t('another user cannot delete a photo', async () => {
  await setDoc(doc(db('alice'), 'photos/RA2'), photo('alice', { reportId: 'RA2' }));
  await assertFails(deleteDoc(doc(db('bob'), 'photos/RA2')));
});
await t('owner deletes own photo', () => assertSucceeds(deleteDoc(doc(db('alice'), 'photos/RA2'))));
await t('reporter deletes own pending, unconfirmed report', () => assertSucceeds(deleteDoc(doc(db('alice'), 'reports/RA2'))));
await t('cannot delete an accepted/repaired report', () => assertFails(deleteDoc(doc(db('alice'), 'reports/RA5'))));
await t('cannot delete a report others confirmed', async () => {
  await create('frank', 'RF1');
  await witness('RF1', 'gina');
  await assertFails(deleteDoc(doc(db('frank'), 'reports/RF1')));
});
await t('cannot delete someone else\'s report', () => assertFails(deleteDoc(doc(db('bob'), 'reports/RA6'))));
await t('reporter anonymises a repaired report', () => assertSucceeds(updateDoc(doc(db('alice'), 'reports/RA5'),
  { reporterUid: 'deleted', description: null, reopenComment: null, updatedAt: serverTimestamp() })));
await t('cannot anonymise someone else\'s report', () => assertFails(updateDoc(doc(db('bob'), 'reports/RA6'),
  { reporterUid: 'deleted', description: null, updatedAt: serverTimestamp() })));
await t('anonymising must drop the complaint text', () => assertFails(updateDoc(doc(db('alice'), 'reports/RA6'),
  { reporterUid: 'deleted', description: 'still here', updatedAt: serverTimestamp() })));
await t('witness removes own confirmation', async () => {
  const d = db('gina');
  const b = writeBatch(d);
  b.delete(doc(d, 'reports/RF1/witnesses/gina'));
  b.update(doc(d, 'reports/RF1'), { witnessUids: arrayRemove('gina'), updatedAt: serverTimestamp() });
  await assertSucceeds(b.commit());
});
await t('cannot remove someone else from the list', () => assertFails(updateDoc(doc(db('bob'), 'reports/R1'),
  { witnessUids: arrayRemove('carol'), updatedAt: serverTimestamp() })));
await t('cannot delete someone else\'s confirmation', () => assertFails(deleteDoc(doc(db('bob'), 'reports/R1/witnesses/carol'))));
await t('delete own daily-limit counter', () => assertSucceeds(deleteDoc(doc(db('erin'), 'userStats/erin'))));
await t('cannot delete another user\'s counter', () => assertFails(deleteDoc(doc(db('bob'), 'userStats/alice'))));

console.log('User profile (language, onboarding)');
const profile = (extra = {}) => ({ language: 'bangla', onboardingCompleted: false, consentAt: null,
  updatedAt: serverTimestamp(), ...extra });
await t('user creates own profile', () => assertSucceeds(setDoc(doc(db('hana'), 'users/hana'), profile())));
await t('user completes onboarding', () => assertSucceeds(setDoc(doc(db('hana'), 'users/hana'),
  profile({ onboardingCompleted: true, consentAt: '2026-10-23T10:00:00Z' }))));
await t('user reads own profile', () => assertSucceeds(getDoc(doc(db('hana'), 'users/hana'))));
await t('cannot read someone else\'s profile', () => assertFails(getDoc(doc(db('bob'), 'users/hana'))));
await t('cannot write someone else\'s profile', () => assertFails(setDoc(doc(db('bob'), 'users/hana'), profile())));
await t('unknown fields rejected', () => assertFails(setDoc(doc(db('hana'), 'users/hana'), profile({ role: 'officer' }))));
await t('language must be one of system/bangla/english', () => assertFails(setDoc(doc(db('hana'), 'users/hana'),
  profile({ language: 'fr' }))));
await t('delete own profile', () => assertSucceeds(deleteDoc(doc(db('hana'), 'users/hana'))));

console.log('Existing flows still work');
await t('officer accepts report', () => assertSucceeds(updateDoc(doc(db('off1'), 'reports/R1'),
  { status: 'inProgress', updatedAt: serverTimestamp() })));
await t('duplicate-merge confirmation increment', () => assertSucceeds(updateDoc(doc(db('bob'), 'reports/R1'),
  { confirmationCount: 2, severity: 4, lastSeen: 'x', updatedAt: serverTimestamp() })));
await t('reporter adds address', () => assertSucceeds(updateDoc(doc(db('alice'), 'reports/RA4'),
  { address: 'Road 1', updatedAt: serverTimestamp() })));

await env.cleanup();
console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
