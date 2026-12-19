import { useState, useRef, useEffect } from 'react';
import {
  MapPin,
  Search,
  Plus,
  ChevronDown,
  X,
  Compass,
  Repeat,
  Sparkles,
} from 'lucide-react';
import {
  NEIGHBORHOODS,
  RADIUS_OPTIONS,
  QUICK_FILTER_TAGS,
} from '../data/mockGear';

export default function HeaderBar({
  selectedHub,
  onSelectHub,
  radiusKm,
  onSelectRadius,
  searchQuery,
  onSearchChange,
  onlySwap,
  onToggleOnlySwap,
  maxPrice,
  onSetMaxPrice,
  onOpenListModal,
  onOpenBountyModal,
  bountyCount,
}) {
  const [locationOpen, setLocationOpen] = useState(false);
  const dropdownRef = useRef(null);

  const currentHub =
    NEIGHBORHOODS.find((h) => h.id === selectedHub) || NEIGHBORHOODS[0];

  useEffect(() => {
    function handleOutsideClick(e) {
      if (dropdownRef.current && !dropdownRef.current.contains(e.target)) {
        setLocationOpen(false);
      }
    }
    document.addEventListener('mousedown', handleOutsideClick);
    return () => document.removeEventListener('mousedown', handleOutsideClick);
  }, []);

  const handleQuickTag = (tag) => {
    if (tag.onlySwap) {
      onToggleOnlySwap(!onlySwap);
      return;
    }
    if (tag.maxPrice) {
      onSetMaxPrice(maxPrice === tag.maxPrice ? null : tag.maxPrice);
      return;
    }
    onSearchChange(searchQuery === tag.query ? '' : tag.query);
  };

  const isTagActive = (tag) => {
    if (tag.onlySwap) return onlySwap;
    if (tag.maxPrice) return maxPrice === tag.maxPrice;
    return (
      searchQuery.trim().toLowerCase() === tag.query.toLowerCase() &&
      tag.query !== ''
    );
  };

  return (
    <header className="sticky top-0 z-30 border-b border-slate-200/80 bg-white/90 backdrop-blur-md">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        {/* Top Row: Brand, Location Chip, Actions */}
        <div className="flex flex-wrap items-center justify-between gap-3 py-3.5">
          {/* Brand + Location Selector */}
          <div className="flex flex-wrap items-center gap-3 sm:gap-4">
            <div className="flex items-center gap-2.5">
              <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gradient-to-br from-orange-500 to-amber-600 text-white shadow-sm shadow-orange-500/25">
                <Compass className="h-5 w-5" />
              </div>
              <div>
                <div className="flex items-center gap-1.5">
                  <span className="font-display text-xl font-extrabold tracking-tight text-slate-900">
                    GearShare
                  </span>
                  <span className="hidden rounded-full bg-orange-50 px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wider text-orange-700 ring-1 ring-orange-200/70 sm:inline-block">
                    Beta
                  </span>
                </div>
                <p className="hidden text-xs text-slate-500 sm:block">
                  Niche Hobby &amp; Swap Hub
                </p>
              </div>
            </div>

            {/* Active Location Selector Chip */}
            <div className="relative" ref={dropdownRef}>
              <button
                type="button"
                onClick={() => setLocationOpen((prev) => !prev)}
                className="group inline-flex items-center gap-2 rounded-full border border-slate-200 bg-slate-50/90 px-3.5 py-1.5 text-xs font-medium text-slate-700 transition hover:border-orange-300 hover:bg-orange-50/60 hover:text-slate-900"
                aria-expanded={locationOpen}
              >
                <MapPin className="h-3.5 w-3.5 text-orange-600" />
                <span className="max-w-[190px] truncate sm:max-w-none">
                  {currentHub.label} • within {radiusKm} km
                </span>
                <ChevronDown
                  className={`h-3.5 w-3.5 text-slate-400 transition-transform ${
                    locationOpen ? 'rotate-180' : ''
                  }`}
                />
              </button>

              {locationOpen && (
                <div className="absolute left-0 mt-2 w-72 rounded-2xl border border-slate-200 bg-white p-4 shadow-xl shadow-slate-900/10 z-50">
                  <div className="mb-3">
                    <p className="text-xs font-semibold uppercase tracking-wider text-slate-400">
                      Neighborhood Hub
                    </p>
                    <div className="mt-2 space-y-1">
                      {NEIGHBORHOODS.map((hub) => {
                        const active = hub.id === selectedHub;
                        return (
                          <button
                            key={hub.id}
                            type="button"
                            onClick={() => onSelectHub(hub.id)}
                            className={`flex w-full flex-col rounded-xl px-3 py-2 text-left transition ${
                              active
                                ? 'bg-orange-50 text-orange-900 ring-1 ring-orange-200'
                                : 'hover:bg-slate-50 text-slate-700'
                            }`}
                          >
                            <span className="text-sm font-semibold">
                              {hub.label}
                            </span>
                            <span className="text-[11px] text-slate-500">
                              {hub.area}
                            </span>
                          </button>
                        );
                      })}
                    </div>
                  </div>

                  <div className="border-t border-slate-100 pt-3">
                    <div className="flex items-center justify-between">
                      <p className="text-xs font-semibold uppercase tracking-wider text-slate-400">
                        Pickup Radius
                      </p>
                      <span className="font-mono text-xs font-semibold text-orange-600">
                        {radiusKm} km
                      </span>
                    </div>
                    <div className="mt-2 grid grid-cols-4 gap-1.5">
                      {RADIUS_OPTIONS.map((r) => (
                        <button
                          key={r}
                          type="button"
                          onClick={() => onSelectRadius(r)}
                          className={`rounded-lg py-1.5 font-mono text-xs font-semibold transition ${
                            radiusKm === r
                              ? 'bg-slate-900 text-white'
                              : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                          }`}
                        >
                          {r} km
                        </button>
                      ))}
                    </div>
                  </div>
                </div>
              )}
            </div>
          </div>

          {/* Right CTA Buttons */}
          <div className="flex items-center gap-2.5">
            <button
              type="button"
              onClick={onOpenBountyModal}
              className="hidden items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3.5 py-2 text-xs font-semibold text-slate-700 shadow-xs transition hover:border-slate-300 hover:bg-slate-50 md:inline-flex"
            >
              <Sparkles className="h-3.5 w-3.5 text-amber-500" />
              <span>Gear Bounties</span>
              <span className="rounded-full bg-amber-100 px-1.5 py-0.5 font-mono text-[10px] font-bold text-amber-800">
                {bountyCount}
              </span>
            </button>

            <button
              type="button"
              onClick={onOpenListModal}
              className="inline-flex items-center gap-1.5 rounded-xl bg-orange-600 px-4 py-2 text-sm font-semibold text-white shadow-sm shadow-orange-600/20 transition hover:bg-orange-700 active:scale-[0.98]"
            >
              <Plus className="h-4 w-4" />
              <span>List Your Gear</span>
            </button>
          </div>
        </div>

        {/* Second Row: Search Bar + Quick Filter Tags */}
        <div className="flex flex-col gap-2.5 pb-3.5 lg:flex-row lg:items-center lg:gap-4">
          <div className="relative flex-1">
            <Search className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => onSearchChange(e.target.value)}
              placeholder="Search cameras, 3000mm tents, Brass Birmingham, synths, or neighborhoods..."
              className="w-full rounded-xl border border-slate-200 bg-slate-50/70 py-2.5 pl-10 pr-9 text-sm text-slate-900 placeholder:text-slate-400 transition focus:border-orange-400 focus:bg-white focus:outline-none focus:ring-3 focus:ring-orange-500/15"
            />
            {searchQuery && (
              <button
                type="button"
                onClick={() => onSearchChange('')}
                className="absolute right-3 top-1/2 -translate-y-1/2 rounded-full p-0.5 text-slate-400 hover:bg-slate-200 hover:text-slate-700"
                aria-label="Clear search"
              >
                <X className="h-3.5 w-3.5" />
              </button>
            )}
          </div>

          {/* Quick Filter Tags */}
          <div className="no-scrollbar flex items-center gap-1.5 overflow-x-auto pb-0.5 lg:pb-0">
            <span className="shrink-0 text-[11px] font-semibold uppercase tracking-wider text-slate-400 mr-1">
              Quick:
            </span>
            {QUICK_FILTER_TAGS.map((tag) => {
              const active = isTagActive(tag);
              return (
                <button
                  key={tag.id}
                  type="button"
                  onClick={() => handleQuickTag(tag)}
                  className={`inline-flex shrink-0 items-center gap-1 rounded-full px-3 py-1.5 text-xs font-medium transition ${
                    active
                      ? 'bg-slate-900 text-white shadow-xs'
                      : 'border border-slate-200 bg-white text-slate-600 hover:border-slate-300 hover:bg-slate-50'
                  }`}
                >
                  {tag.onlySwap && <Repeat className="h-3 w-3" />}
                  <span>{tag.label}</span>
                </button>
              );
            })}
          </div>
        </div>
      </div>
    </header>
  );
}
