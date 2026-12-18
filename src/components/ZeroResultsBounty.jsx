import { useState } from 'react';
import {
  Sparkles,
  Send,
  CheckCircle2,
  MapPin,
  Calendar,
  IndianRupee,
  RotateCcw,
} from 'lucide-react';
import { CATEGORIES } from '../data/mockGear';

export default function ZeroResultsBounty({
  searchQuery,
  activeCategory,
  onResetFilters,
  bounties,
  onAddBounty,
  compactMode = false,
}) {
  const [title, setTitle] = useState(searchQuery || '');
  const [category, setCategory] = useState(
    activeCategory !== 'all' ? activeCategory : 'camera'
  );
  const [maxBudget, setMaxBudget] = useState('800');
  const [neededDates, setNeededDates] = useState('This Weekend');
  const [area, setArea] = useState('Koramangala / HSR');
  const [notes, setNotes] = useState('');
  const [submitted, setSubmitted] = useState(false);

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!title.trim()) return;

    onAddBounty({
      id: `bounty-${Date.now()}`,
      title: title.trim(),
      category,
      maxDailyBudget: Number(maxBudget) || 500,
      neededDates: neededDates.trim() || 'Flexible',
      requesterArea: area.trim() || 'Bangalore South',
      notes: notes.trim() || 'Open to pickup within 5 km.',
      createdAt: 'Just now',
    });

    setSubmitted(true);
    setTitle('');
    setNotes('');
  };

  return (
    <div className="rounded-3xl border border-slate-200 bg-white p-6 shadow-xs sm:p-8">
      <div className="grid gap-8 lg:grid-cols-12">
        {/* Left: Zero-results message + Bounty Form */}
        <div className="lg:col-span-7">
          {!compactMode && (
            <div className="mb-5 flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-amber-200/80 bg-amber-50/70 px-4 py-3">
              <div>
                <p className="text-sm font-bold text-slate-900">
                  No local gear matched your exact filters
                </p>
                <p className="text-xs text-slate-600">
                  Post a Gear Bounty to ping nearby verified owners, or clear
                  filters to browse all listings.
                </p>
              </div>
              <button
                type="button"
                onClick={onResetFilters}
                className="inline-flex items-center gap-1.5 rounded-xl bg-white px-3 py-1.5 text-xs font-semibold text-slate-800 shadow-xs ring-1 ring-slate-200 hover:bg-slate-50"
              >
                <RotateCcw className="h-3.5 w-3.5" />
                <span>Reset Filters</span>
              </button>
            </div>
          )}

          <div className="flex items-center gap-2.5">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-orange-100 text-orange-600">
              <Sparkles className="h-5 w-5" />
            </div>
            <div>
              <h2 className="font-display text-lg font-bold text-slate-900">
                Request Gear Wishlist / Bounty
              </h2>
              <p className="text-xs text-slate-500">
                Notify verified hobbyists within 5 km who haven&apos;t listed
                this gear yet.
              </p>
            </div>
          </div>

          {submitted ? (
            <div className="mt-6 rounded-2xl border border-emerald-200 bg-emerald-50 p-5">
              <div className="flex items-start gap-3">
                <CheckCircle2 className="mt-0.5 h-5 w-5 shrink-0 text-emerald-600" />
                <div>
                  <h3 className="text-sm font-bold text-emerald-950">
                    Bounty broadcasted to nearby owners!
                  </h3>
                  <p className="mt-1 text-xs text-emerald-800">
                    Your wishlist request is live in the neighborhood bounty
                    board. Verified owners with matching gear get an instant
                    ping.
                  </p>
                  <button
                    type="button"
                    onClick={() => setSubmitted(false)}
                    className="mt-3 rounded-lg bg-emerald-600 px-3 py-1.5 text-xs font-semibold text-white hover:bg-emerald-700"
                  >
                    Post Another Bounty
                  </button>
                </div>
              </div>
            </div>
          ) : (
            <form onSubmit={handleSubmit} className="mt-5 space-y-4">
              <div className="grid gap-4 sm:grid-cols-2">
                <div className="sm:col-span-2">
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    What gear are you looking for? *
                  </label>
                  <input
                    type="text"
                    required
                    value={title}
                    onChange={(e) => setTitle(e.target.value)}
                    placeholder="e.g., Nikon Z 24-70mm f/2.8, 6-person tent, Nemesis Board Game"
                    className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2.5 text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none focus:ring-3 focus:ring-orange-500/15"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    Category
                  </label>
                  <select
                    value={category}
                    onChange={(e) => setCategory(e.target.value)}
                    className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3 py-2.5 text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
                  >
                    {CATEGORIES.filter((c) => c.id !== 'all').map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.emoji} {c.label}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    Max Daily Budget (₹ INR)
                  </label>
                  <input
                    type="number"
                    min="100"
                    step="50"
                    value={maxBudget}
                    onChange={(e) => setMaxBudget(e.target.value)}
                    className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2.5 font-mono text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    Needed Dates
                  </label>
                  <input
                    type="text"
                    value={neededDates}
                    onChange={(e) => setNeededDates(e.target.value)}
                    placeholder="e.g., Dec 12 – Dec 14"
                    className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2.5 text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    Pickup Neighborhood
                  </label>
                  <input
                    type="text"
                    value={area}
                    onChange={(e) => setArea(e.target.value)}
                    className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2.5 text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
                  />
                </div>
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-slate-700">
                  Specs or Swap Offer (Optional)
                </label>
                <textarea
                  rows={2}
                  value={notes}
                  onChange={(e) => setNotes(e.target.value)}
                  placeholder="Mention accessories needed or gear you'd like to offer as a swap..."
                  className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2 text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
                />
              </div>

              <button
                type="submit"
                className="inline-flex items-center gap-2 rounded-xl bg-slate-900 px-5 py-2.5 text-sm font-semibold text-white transition hover:bg-orange-600"
              >
                <Send className="h-4 w-4" />
                <span>Post Gear Bounty</span>
              </button>
            </form>
          )}
        </div>

        {/* Right: Active Neighborhood Bounties */}
        <div className="border-t border-slate-100 pt-6 lg:col-span-5 lg:border-l lg:border-t-0 lg:pl-8 lg:pt-0">
          <div className="flex items-center justify-between">
            <h3 className="text-xs font-bold uppercase tracking-wider text-slate-400">
              Active Local Bounties ({bounties.length})
            </h3>
            <span className="rounded-full bg-emerald-50 px-2 py-0.5 text-[11px] font-semibold text-emerald-700">
              Live Feed
            </span>
          </div>

          <div className="mt-3 space-y-3 max-h-[360px] overflow-y-auto pr-1">
            {bounties.map((b) => {
              const cat =
                CATEGORIES.find((c) => c.id === b.category) || CATEGORIES[1];
              return (
                <div
                  key={b.id}
                  className="rounded-2xl border border-slate-200/80 bg-[#F8F7F4] p-3.5"
                >
                  <div className="flex items-start justify-between gap-2">
                    <span className="text-xs font-semibold text-slate-600">
                      {cat.emoji} {cat.shortLabel}
                    </span>
                    <span className="font-mono text-[11px] text-slate-400">
                      {b.createdAt}
                    </span>
                  </div>
                  <p className="mt-1 font-display text-sm font-bold text-slate-900">
                    {b.title}
                  </p>
                  <p className="mt-1 text-xs text-slate-600">{b.notes}</p>
                  <div className="mt-2.5 flex flex-wrap items-center gap-3 text-[11px] font-medium text-slate-500">
                    <span className="inline-flex items-center gap-1 text-emerald-700 font-semibold">
                      <IndianRupee className="h-3 w-3" />
                      Up to ₹{b.maxDailyBudget}/day
                    </span>
                    <span className="inline-flex items-center gap-1">
                      <Calendar className="h-3 w-3" />
                      {b.neededDates}
                    </span>
                    <span className="inline-flex items-center gap-1">
                      <MapPin className="h-3 w-3 text-orange-500" />
                      {b.requesterArea}
                    </span>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </div>
  );
}
