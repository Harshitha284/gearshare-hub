import { useState } from 'react';
import {
  MessageSquarePlus,
  Bug,
  Lightbulb,
  Heart,
  X,
  Send,
  CheckCircle2,
} from 'lucide-react';

export default function FeedbackWidget() {
  const [isOpen, setIsOpen] = useState(false);
  const [kind, setKind] = useState('feedback'); // 'feedback' | 'bug' | 'idea'
  const [message, setMessage] = useState('');
  const [submitted, setSubmitted] = useState(false);

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!message.trim()) return;
    setSubmitted(true);
    setMessage('');
  };

  return (
    <div className="fixed bottom-5 right-5 z-40">
      {isOpen && (
        <div className="mb-3 w-80 sm:w-96 overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xl shadow-slate-900/15">
          <div className="flex items-center justify-between border-b border-slate-100 bg-slate-900 px-4 py-3 text-white">
            <div className="flex items-center gap-2">
              <MessageSquarePlus className="h-4 w-4 text-orange-400" />
              <span className="text-xs font-bold tracking-wide">
                Quick Feedback / Report Bug
              </span>
            </div>
            <button
              type="button"
              onClick={() => {
                setIsOpen(false);
                setSubmitted(false);
              }}
              className="rounded-lg p-1 text-slate-400 hover:bg-white/10 hover:text-white"
              aria-label="Close feedback dialogue"
            >
              <X className="h-4 w-4" />
            </button>
          </div>

          <div className="p-4">
            {submitted ? (
              <div className="py-4 text-center">
                <CheckCircle2 className="mx-auto h-8 w-8 text-emerald-600" />
                <p className="mt-2 font-display text-sm font-bold text-slate-900">
                  Thanks for helping improve GearShare!
                </p>
                <p className="mt-1 text-xs text-slate-500">
                  Your note has been logged for our product &amp; safety team.
                </p>
                <button
                  type="button"
                  onClick={() => {
                    setSubmitted(false);
                    setIsOpen(false);
                  }}
                  className="mt-3 rounded-xl bg-slate-900 px-4 py-1.5 text-xs font-semibold text-white hover:bg-orange-600"
                >
                  Close
                </button>
              </div>
            ) : (
              <form onSubmit={handleSubmit} className="space-y-3">
                <div className="grid grid-cols-3 gap-1.5">
                  {[
                    { id: 'feedback', label: 'Feedback', icon: Heart },
                    { id: 'bug', label: 'Report Bug', icon: Bug },
                    { id: 'idea', label: 'Idea', icon: Lightbulb },
                  ].map((opt) => {
                    const Icon = opt.icon;
                    const active = kind === opt.id;
                    return (
                      <button
                        key={opt.id}
                        type="button"
                        onClick={() => setKind(opt.id)}
                        className={`inline-flex items-center justify-center gap-1 rounded-xl py-1.5 text-[11px] font-semibold transition ${
                          active
                            ? 'bg-orange-600 text-white'
                            : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                        }`}
                      >
                        <Icon className="h-3 w-3" />
                        <span>{opt.label}</span>
                      </button>
                    );
                  })}
                </div>

                <textarea
                  rows={3}
                  required
                  value={message}
                  onChange={(e) => setMessage(e.target.value)}
                  placeholder={
                    kind === 'bug'
                      ? 'Describe what broke or behaved unexpectedly...'
                      : 'Tell us what you liked or what gear category we should add next...'
                  }
                  className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3 py-2 text-xs text-slate-900 placeholder:text-slate-400 focus:border-orange-400 focus:bg-white focus:outline-none"
                />

                <button
                  type="submit"
                  className="inline-flex w-full items-center justify-center gap-1.5 rounded-xl bg-slate-900 py-2 text-xs font-semibold text-white transition hover:bg-orange-600"
                >
                  <Send className="h-3.5 w-3.5" />
                  <span>Send to GearShare Team</span>
                </button>
              </form>
            )}
          </div>
        </div>
      )}

      <button
        type="button"
        onClick={() => setIsOpen((prev) => !prev)}
        className="inline-flex items-center gap-2 rounded-full bg-slate-900 px-4 py-2.5 text-xs font-semibold text-white shadow-lg shadow-slate-900/25 transition hover:bg-orange-600 active:scale-95"
      >
        <MessageSquarePlus className="h-4 w-4 text-orange-400" />
        <span>Quick Feedback / Report Bug</span>
      </button>
    </div>
  );
}
