import { useState, useEffect } from 'react';
import {
  X,
  Camera,
  Upload,
  CheckCircle2,
  ShieldCheck,
  AlertTriangle,
  ChevronRight,
  ChevronLeft,
  Lock,
  ScanLine,
  Zap,
} from 'lucide-react';

const CHECKLIST_STEPS = [
  {
    id: 'front',
    title: 'Front / Lens & Primary Element',
    shortTitle: 'Front / Lens',
    instruction:
      'Frame the entire front face or glass element in bright light — verify optics, tent shell, box lid, or faceplate.',
    tagLabel: 'FRONT-LENS-OK',
  },
  {
    id: 'back',
    title: 'Rear / Mount, Zippers & Ports',
    shortTitle: 'Rear / Mount',
    instruction:
      'Capture rear LCD, bayonet mount contacts, tent pole hubs, or rear I/O jacks clearly.',
    tagLabel: 'REAR-MOUNT-OK',
  },
  {
    id: 'serial',
    title: 'Serial Number Tag Verification',
    shortTitle: 'Serial Number Tag',
    instruction:
      'Photograph the physical serial sticker or engraved plate to match the registered ID.',
    tagLabel: 'SERIAL-TAG-VERIFIED',
  },
  {
    id: 'scratches',
    title: 'Scratch / Damage Log',
    shortTitle: 'Scratch / Damage Log',
    instruction:
      'Document any pre-existing scuffs, micro-scratches, or confirm factory-clean condition.',
    tagLabel: 'DAMAGE-LOG-LOCKED',
  },
];

export default function HandoverCheckInModal({ item, onClose }) {
  const [stepIdx, setStepIdx] = useState(0);
  const [captures, setCaptures] = useState({});
  const [serialConfirmed, setSerialConfirmed] = useState(true);
  const [scratchSeverity, setScratchSeverity] = useState('none'); // 'none' | 'minor' | 'notable'
  const [scratchNote, setScratchNote] = useState('');
  const [completedReceipt, setCompletedReceipt] = useState(false);

  useEffect(() => {
    if (!item) return;
    setStepIdx(0);
    setCaptures({});
    setSerialConfirmed(true);
    setScratchSeverity('none');
    setScratchNote('');
    setCompletedReceipt(false);
  }, [item]);

  if (!item) return null;

  const currentStep = CHECKLIST_STEPS[stepIdx];
  const capturedCount = Object.keys(captures).length;
  const allCaptured = capturedCount === CHECKLIST_STEPS.length;

  const buildDemoCapture = () => {
    const now = new Date();
    const timestamp = now.toLocaleTimeString('en-IN', {
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
    });
    const hash = Math.random().toString(36).substring(2, 8).toUpperCase();
    return {
      mode: 'simulated',
      previewUrl: item.image,
      timestamp,
      geo: '12.9352° N, 77.6245° E',
      hash: `GS-${hash}`,
    };
  };

  const simulateCapture = (stepId) => {
    setCaptures((prev) => ({
      ...prev,
      [stepId]: buildDemoCapture(),
    }));
  };

  const populateAllDemoPhotos = () => {
    const filled = {};
    CHECKLIST_STEPS.forEach((step) => {
      filled[step.id] = buildDemoCapture();
    });
    setCaptures(filled);
    setSerialConfirmed(true);
    setScratchNote(
      'Demo baseline: Optics & mount spotless; tiny 1mm surface scuff on baseplate logged.'
    );
    setScratchSeverity('minor');
  };

  const handleFileUpload = (stepId, event) => {
    const file = event.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      const now = new Date();
      setCaptures((prev) => ({
        ...prev,
        [stepId]: {
          mode: 'upload',
          previewUrl: reader.result,
          fileName: file.name,
          timestamp: now.toLocaleTimeString('en-IN', {
            hour: '2-digit',
            minute: '2-digit',
          }),
          geo: '12.9352° N, 77.6245° E',
          hash: `UP-${Math.random().toString(36).substring(2, 7).toUpperCase()}`,
        },
      }));
    };
    reader.readAsDataURL(file);
  };

  const currentCapture = captures[currentStep.id];

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs"
      onClick={onClose}
    >
      <div
        className="relative flex max-h-[92vh] w-full max-w-2xl flex-col overflow-hidden rounded-3xl bg-white shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Header */}
        <div className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-200 px-6 py-4">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-orange-100 text-orange-600">
              <ScanLine className="h-5 w-5" />
            </div>
            <div>
              <h2 className="font-display text-lg font-extrabold text-slate-900">
                Handover Check-In Protocol
              </h2>
              <p className="text-xs text-slate-500">
                {item.title} • {item.owner.name}
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2">
            {!completedReceipt && (
              <button
                type="button"
                onClick={populateAllDemoPhotos}
                className="inline-flex items-center gap-1.5 rounded-xl bg-amber-50 px-3 py-1.5 text-xs font-bold text-amber-800 ring-1 ring-amber-300/80 transition hover:bg-amber-100"
              >
                <Zap className="h-3.5 w-3.5 text-amber-600" />
                <span>One-Tap Demo: Fill All 4 Photos</span>
              </button>
            )}
            <button
              type="button"
              onClick={onClose}
              className="rounded-xl p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
              aria-label="Close check-in modal"
            >
              <X className="h-5 w-5" />
            </button>
          </div>
        </div>

        {/* Stepper Bar */}
        {!completedReceipt && (
          <div className="border-b border-slate-100 bg-[#F8F7F4] px-6 py-3">
            <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
              {CHECKLIST_STEPS.map((step, idx) => {
                const done = Boolean(captures[step.id]);
                const active = idx === stepIdx;
                return (
                  <button
                    key={step.id}
                    type="button"
                    onClick={() => setStepIdx(idx)}
                    className={`flex items-center gap-2 rounded-xl px-2.5 py-2 text-left transition ${
                      active
                        ? 'bg-white shadow-xs ring-2 ring-orange-500'
                        : done
                        ? 'bg-emerald-50 text-emerald-900 ring-1 ring-emerald-200'
                        : 'bg-white/60 text-slate-500 ring-1 ring-slate-200/80 hover:bg-white'
                    }`}
                  >
                    <span
                      className={`flex h-5 w-5 shrink-0 items-center justify-center rounded-full font-mono text-[11px] font-bold ${
                        done
                          ? 'bg-emerald-600 text-white'
                          : active
                          ? 'bg-orange-600 text-white'
                          : 'bg-slate-200 text-slate-600'
                      }`}
                    >
                      {done ? '✓' : idx + 1}
                    </span>
                    <span className="truncate text-xs font-semibold">
                      {step.shortTitle}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        )}

        {/* Body */}
        <div className="flex-1 overflow-y-auto p-6">
          {completedReceipt ? (
            <div className="space-y-5">
              <div className="rounded-2xl border border-emerald-200 bg-emerald-50 p-5 text-center">
                <div className="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-emerald-600 text-white">
                  <ShieldCheck className="h-6 w-6" />
                </div>
                <h3 className="mt-3 font-display text-xl font-extrabold text-emerald-950">
                  4-Point Handover Sealed &amp; Timestamped
                </h3>
                <p className="mt-1 text-xs text-emerald-800">
                  Both parties now share an immutable photo baseline. Your ₹
                  {item.deposit.toLocaleString('en-IN')} refundable deposit is
                  protected against pre-existing wear disputes.
                </p>
              </div>

              <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
                {CHECKLIST_STEPS.map((s) => {
                  const cap = captures[s.id];
                  return (
                    <div
                      key={s.id}
                      className="overflow-hidden rounded-xl border border-slate-200 bg-slate-50"
                    >
                      <div className="aspect-square bg-slate-200 relative">
                        {cap && (
                          <img
                            src={cap.previewUrl}
                            alt={s.shortTitle}
                            className="h-full w-full object-cover"
                          />
                        )}
                        <span className="absolute bottom-1.5 left-1.5 rounded bg-slate-900/80 px-1.5 py-0.5 font-mono text-[9px] text-white">
                          {cap?.hash}
                        </span>
                      </div>
                      <div className="p-2">
                        <p className="text-[11px] font-bold text-slate-800">
                          {s.shortTitle}
                        </p>
                        <p className="font-mono text-[10px] text-slate-500">
                          {cap?.timestamp}
                        </p>
                      </div>
                    </div>
                  );
                })}
              </div>

              <div className="rounded-2xl border border-slate-200 bg-[#F8F7F4] p-4 text-xs text-slate-700 space-y-1.5">
                <div className="flex justify-between">
                  <span className="text-slate-500">Serial Number Match:</span>
                  <span className="font-mono font-semibold text-slate-900">
                    {item.serialNumber} (
                    {serialConfirmed ? 'Confirmed' : 'Flagged'})
                  </span>
                </div>
                <div className="flex justify-between">
                  <span className="text-slate-500">Scratch / Damage Log:</span>
                  <span className="font-semibold capitalize text-slate-900">
                    {scratchSeverity === 'none'
                      ? 'Clean — Zero New Marks'
                      : `${scratchSeverity} wear logged`}
                  </span>
                </div>
                {scratchNote && (
                  <p className="pt-1 text-slate-600 italic">
                    Note: &ldquo;{scratchNote}&rdquo;
                  </p>
                )}
              </div>
            </div>
          ) : (
            <div className="space-y-5">
              <div>
                <div className="flex items-center justify-between">
                  <span className="font-mono text-xs font-semibold uppercase tracking-wider text-orange-600">
                    Step {stepIdx + 1} of 4 • {currentStep.tagLabel}
                  </span>
                  <span className="text-xs font-medium text-slate-400">
                    {capturedCount}/4 photos verified
                  </span>
                </div>
                <h3 className="mt-1 font-display text-lg font-bold text-slate-900">
                  {currentStep.title}
                </h3>
                <p className="mt-1 text-xs text-slate-600">
                  {currentStep.instruction}
                </p>
              </div>

              {/* Photo Capture Frame */}
              <div className="relative overflow-hidden rounded-2xl border-2 border-dashed border-slate-300 bg-slate-50">
                {currentCapture ? (
                  <div className="relative aspect-[16/9] w-full bg-slate-900">
                    <img
                      src={currentCapture.previewUrl}
                      alt={currentStep.title}
                      className="h-full w-full object-cover opacity-90"
                    />
                    <div className="absolute inset-0 bg-gradient-to-t from-slate-950/80 via-transparent to-slate-950/30" />

                    {/* Viewfinder Stamp */}
                    <div className="absolute left-3 top-3 inline-flex items-center gap-1.5 rounded-full bg-emerald-500 px-2.5 py-1 text-[11px] font-bold text-white shadow">
                      <CheckCircle2 className="h-3.5 w-3.5" />
                      <span>Photo Timestamped</span>
                    </div>

                    <div className="absolute bottom-3 left-3 right-3 flex flex-wrap items-center justify-between gap-2 font-mono text-[11px] text-white/90">
                      <span>
                        {currentCapture.timestamp} • {currentCapture.geo}
                      </span>
                      <span className="rounded bg-white/20 px-2 py-0.5 backdrop-blur-xs">
                        Hash: {currentCapture.hash}
                      </span>
                    </div>
                  </div>
                ) : (
                  <div className="flex flex-col items-center justify-center px-6 py-10 text-center">
                    <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-white shadow-xs ring-1 ring-slate-200 text-slate-600">
                      <Camera className="h-6 w-6" />
                    </div>
                    <p className="mt-3 text-sm font-semibold text-slate-800">
                      Capture {currentStep.shortTitle} inspection photo
                    </p>
                    <p className="mt-1 max-w-sm text-xs text-slate-500">
                      Upload a real photo, simulate this step, or use{' '}
                      <strong>One-Tap Demo</strong> above to populate all 4
                      photos immediately.
                    </p>
                  </div>
                )}

                {/* Capture Action Buttons */}
                <div className="flex flex-wrap items-center justify-center gap-3 border-t border-slate-200 bg-white px-4 py-3">
                  <button
                    type="button"
                    onClick={() => simulateCapture(currentStep.id)}
                    className="inline-flex items-center gap-2 rounded-xl bg-slate-900 px-4 py-2 text-xs font-semibold text-white transition hover:bg-orange-600"
                  >
                    <Camera className="h-3.5 w-3.5" />
                    <span>
                      {currentCapture
                        ? 'Retake Simulated Capture'
                        : 'Simulate Camera Capture'}
                    </span>
                  </button>

                  <label className="inline-flex cursor-pointer items-center gap-2 rounded-xl border border-slate-200 bg-slate-50 px-4 py-2 text-xs font-semibold text-slate-700 transition hover:bg-slate-100">
                    <Upload className="h-3.5 w-3.5" />
                    <span>Upload Photo</span>
                    <input
                      type="file"
                      accept="image/*"
                      onChange={(e) => handleFileUpload(currentStep.id, e)}
                      className="hidden"
                    />
                  </label>
                </div>
              </div>

              {/* Step-Specific Verification Inputs */}
              {currentStep.id === 'serial' && (
                <div className="rounded-2xl border border-slate-200 bg-[#F8F7F4] p-4">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <span className="text-xs font-semibold text-slate-500">
                        Registered Gear Serial ID
                      </span>
                      <p className="font-mono text-sm font-bold text-slate-900">
                        {item.serialNumber}
                      </p>
                    </div>
                    <label className="inline-flex items-center gap-2 rounded-xl bg-white px-3 py-2 text-xs font-semibold text-slate-800 ring-1 ring-slate-200 cursor-pointer">
                      <input
                        type="checkbox"
                        checked={serialConfirmed}
                        onChange={(e) => setSerialConfirmed(e.target.checked)}
                        className="h-4 w-4 rounded border-slate-300 text-orange-600 focus:ring-orange-500"
                      />
                      <span>Physical serial tag matches</span>
                    </label>
                  </div>
                </div>
              )}

              {currentStep.id === 'scratches' && (
                <div className="rounded-2xl border border-slate-200 bg-[#F8F7F4] p-4 space-y-3">
                  <div className="flex items-center gap-2 text-xs font-bold text-slate-800">
                    <AlertTriangle className="h-4 w-4 text-amber-600" />
                    <span>Log Pre-Existing Marks / Damage</span>
                  </div>

                  <div className="grid grid-cols-3 gap-2">
                    {[
                      { id: 'none', label: 'Clean / Mint' },
                      { id: 'minor', label: 'Minor Scuffs' },
                      { id: 'notable', label: 'Visible Dent/Wear' },
                    ].map((opt) => (
                      <button
                        key={opt.id}
                        type="button"
                        onClick={() => setScratchSeverity(opt.id)}
                        className={`rounded-xl py-2 text-xs font-semibold transition ${
                          scratchSeverity === opt.id
                            ? 'bg-slate-900 text-white'
                            : 'bg-white text-slate-700 ring-1 ring-slate-200 hover:bg-slate-50'
                        }`}
                      >
                        {opt.label}
                      </button>
                    ))}
                  </div>

                  <textarea
                    rows={2}
                    value={scratchNote}
                    onChange={(e) => setScratchNote(e.target.value)}
                    placeholder="Optional note (e.g., '2mm paint rub near tripod thread, verified with owner')"
                    className="w-full rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs text-slate-900 focus:border-orange-400 focus:outline-none"
                  />
                </div>
              )}
            </div>
          )}
        </div>

        {/* Footer Controls */}
        <div className="flex items-center justify-between border-t border-slate-200 bg-white px-6 py-4">
          {completedReceipt ? (
            <button
              type="button"
              onClick={onClose}
              className="ml-auto rounded-xl bg-slate-900 px-5 py-2.5 text-sm font-semibold text-white hover:bg-orange-600"
            >
              Done &amp; Return to Hub
            </button>
          ) : (
            <>
              <button
                type="button"
                disabled={stepIdx === 0}
                onClick={() => setStepIdx((i) => Math.max(0, i - 1))}
                className="inline-flex items-center gap-1 rounded-xl border border-slate-200 px-3.5 py-2 text-xs font-semibold text-slate-700 disabled:opacity-40 hover:bg-slate-50"
              >
                <ChevronLeft className="h-4 w-4" />
                <span>Previous</span>
              </button>

              <div className="flex items-center gap-2">
                {stepIdx < CHECKLIST_STEPS.length - 1 ? (
                  <button
                    type="button"
                    onClick={() =>
                      setStepIdx((i) =>
                        Math.min(CHECKLIST_STEPS.length - 1, i + 1)
                      )
                    }
                    className="inline-flex items-center gap-1.5 rounded-xl bg-slate-900 px-4 py-2 text-xs font-semibold text-white hover:bg-orange-600"
                  >
                    <span>Next Step</span>
                    <ChevronRight className="h-4 w-4" />
                  </button>
                ) : (
                  <button
                    type="button"
                    onClick={() => {
                      if (!allCaptured) {
                        const filled = { ...captures };
                        CHECKLIST_STEPS.forEach((s) => {
                          if (!filled[s.id]) {
                            filled[s.id] = buildDemoCapture();
                          }
                        });
                        setCaptures(filled);
                      }
                      setCompletedReceipt(true);
                    }}
                    className="inline-flex items-center gap-2 rounded-xl bg-emerald-600 px-5 py-2.5 text-xs font-semibold text-white shadow-sm hover:bg-emerald-700"
                  >
                    <Lock className="h-3.5 w-3.5" />
                    <span>
                      {allCaptured
                        ? 'Seal & Lock Handover'
                        : 'Auto-Capture Remaining & Seal'}
                    </span>
                  </button>
                )}
              </div>
            </>
          )}
        </div>
      </div>
    </div>
  );
}
