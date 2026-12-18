import { useState } from 'react';
import {
  MapPin,
  ShieldCheck,
  Repeat,
  Star,
  IndianRupee,
  ArrowUpRight,
  Lock,
} from 'lucide-react';
import { CATEGORIES } from '../data/mockGear';

export default function GearCard({ item, onSelect, isUnlocked = false }) {
  const [imgError, setImgError] = useState(false);

  const categoryMeta =
    CATEGORIES.find((c) => c.id === item.category) || CATEGORIES[0];

  return (
    <article
      onClick={() => onSelect(item)}
      onKeyDown={(e) => {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          onSelect(item);
        }
      }}
      role="button"
      tabIndex={0}
      className="group flex flex-col overflow-hidden rounded-2xl border border-slate-200/90 bg-white text-left shadow-xs transition-all duration-200 hover:-translate-y-0.5 hover:border-orange-300/80 hover:shadow-lg hover:shadow-slate-900/5 focus:outline-none focus:ring-3 focus:ring-orange-500/25 cursor-pointer"
    >
      {/* Image Header */}
      <div className="relative aspect-[4/3] w-full overflow-hidden bg-slate-100">
        {!imgError ? (
          <img
            src={item.image}
            alt={item.title}
            onError={() => setImgError(true)}
            loading="lazy"
            className="h-full w-full object-cover transition-transform duration-500 group-hover:scale-105"
          />
        ) : (
          <div className="flex h-full w-full flex-col items-center justify-center bg-gradient-to-br from-slate-100 to-slate-200 text-slate-400">
            <span className="text-4xl">{categoryMeta.emoji}</span>
            <span className="mt-2 text-xs font-medium">{item.title}</span>
          </div>
        )}

        {/* Top Badges: Public Neighborhood Locality Only */}
        <div className="absolute inset-x-3 top-3 flex items-start justify-between gap-2">
          <span className="inline-flex items-center gap-1 rounded-full bg-slate-900/85 px-2.5 py-1 text-[11px] font-semibold text-white backdrop-blur-sm">
            <MapPin className="h-3 w-3 shrink-0 text-orange-400" />
            <span className="truncate max-w-[175px]">
              {item.neighborhood} • {item.distanceKm.toFixed(1)} km away
            </span>
          </span>

          {item.swapOpen && (
            <span className="inline-flex shrink-0 items-center gap-1 rounded-full bg-amber-50/95 px-2.5 py-1 text-[11px] font-semibold text-amber-800 ring-1 ring-amber-300/70 backdrop-blur-sm">
              <Repeat className="h-3 w-3 text-amber-600" />
              <span>Swap</span>
            </span>
          )}
        </div>

        {/* Category Pill Bottom Left */}
        <div className="absolute bottom-3 left-3 flex items-center gap-1.5">
          <span className="inline-flex items-center gap-1 rounded-lg bg-white/95 px-2 py-1 text-[11px] font-semibold text-slate-800 shadow-xs backdrop-blur-sm">
            <span>{categoryMeta.emoji}</span>
            <span>{categoryMeta.shortLabel}</span>
          </span>
          {isUnlocked ? (
            <span className="inline-flex items-center gap-1 rounded-lg bg-emerald-600/95 px-2 py-1 text-[10px] font-bold text-white shadow-xs backdrop-blur-sm">
              Pickup Pass Unlocked
            </span>
          ) : (
            <span className="inline-flex items-center gap-1 rounded-lg bg-slate-900/75 px-2 py-1 text-[10px] font-medium text-slate-100 backdrop-blur-sm">
              <Lock className="h-2.5 w-2.5 text-emerald-400" />
              Exact address gated
            </span>
          )}
        </div>
      </div>

      {/* Card Body */}
      <div className="flex flex-1 flex-col p-4">
        {/* Owner Row */}
        <div className="mb-1.5 flex items-center justify-between gap-2">
          <span className="truncate text-xs font-semibold text-slate-700">
            {item.owner.name}
          </span>
          <span className="inline-flex shrink-0 items-center gap-0.5 text-xs font-semibold text-slate-700">
            <Star className="h-3 w-3 fill-amber-400 text-amber-400" />
            {item.owner.rating.toFixed(1)}
          </span>
        </div>

        {/* Green Residential Verification Badge */}
        <div className="mb-2.5">
          <span className="inline-flex items-center gap-1 rounded-md bg-emerald-50 px-2 py-1 text-[11px] font-semibold text-emerald-700 ring-1 ring-emerald-200/80">
            <ShieldCheck className="h-3.5 w-3.5 shrink-0 text-emerald-600" />
            <span>✓ Verified Residential Address (Govt ID Authenticated)</span>
          </span>
        </div>

        {/* Title & Subtitle */}
        <h3 className="font-display text-base font-bold leading-snug text-slate-900 group-hover:text-orange-700 transition-colors line-clamp-1">
          {item.title}
        </h3>
        <p className="mt-0.5 text-xs text-slate-500 line-clamp-1">
          {item.subtitle}
        </p>

        {/* Technical Spec Tags */}
        <div className="mt-3 flex flex-wrap gap-1.5">
          {item.specs.slice(0, 3).map((spec) => (
            <span
              key={spec}
              className="rounded-md bg-slate-100 px-2 py-0.5 font-mono text-[11px] font-medium text-slate-700"
            >
              {spec}
            </span>
          ))}
          {item.specs.length > 3 && (
            <span className="rounded-md bg-slate-50 px-1.5 py-0.5 font-mono text-[11px] text-slate-400">
              +{item.specs.length - 3}
            </span>
          )}
        </div>

        {/* Spacer */}
        <div className="mt-auto pt-4">
          <div className="flex items-end justify-between border-t border-slate-100 pt-3">
            <div>
              <div className="flex items-baseline gap-0.5">
                <span className="font-display text-lg font-extrabold text-slate-900">
                  ₹{item.dailyPrice.toLocaleString('en-IN')}
                </span>
                <span className="text-xs font-medium text-slate-500">/day</span>
              </div>
              <div className="mt-0.5 inline-flex items-center gap-1 rounded-md bg-emerald-50/80 px-1.5 py-0.5 text-[11px] font-medium text-emerald-800">
                <IndianRupee className="h-2.5 w-2.5" />
                <span>
                  {item.deposit.toLocaleString('en-IN')} Refundable Deposit
                </span>
              </div>
            </div>

            <span className="inline-flex h-8 w-8 items-center justify-center rounded-xl bg-slate-100 text-slate-600 transition group-hover:bg-orange-600 group-hover:text-white">
              <ArrowUpRight className="h-4 w-4" />
            </span>
          </div>
        </div>
      </div>
    </article>
  );
}
