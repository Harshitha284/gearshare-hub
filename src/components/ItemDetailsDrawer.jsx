import { useState, useMemo, useEffect } from 'react';
import {
  X,
  ShieldCheck,
  MapPin,
  Star,
  Clock,
  Repeat,
  Calendar,
  CheckCircle2,
  Camera,
  PackageCheck,
  Info,
  Lock,
  Unlock,
  Phone,
  Navigation,
  Ticket,
} from 'lucide-react';
import { CATEGORIES } from '../data/mockGear';

const PLATFORM_FEE_RATE = 0.06;

function buildCalendarDays(unavailableDays = []) {
  const days = [];
  const baseDate = new Date(2026, 11, 3); // Dec 3, 2026
  const weekdayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  for (let i = 0; i < 14; i++) {
    const d = new Date(baseDate);
    d.setDate(baseDate.getDate() + i);
    const dayOffset = i + 1;
    days.push({
      offset: dayOffset,
      dayNum: d.getDate(),
      monthShort: 'Dec',
      weekday: weekdayNames[d.getDay()],
      unavailable: unavailableDays.includes(dayOffset),
    });
  }
  return days;
}

export default function ItemDetailsDrawer({
  item,
  isUnlocked,
  onAuthorizeEscrow,
  onClose,
  onStartCheckIn,
}) {
  const [mode, setMode] = useState('rent'); // 'rent' | 'swap'
  const [startOffset, setStartOffset] = useState(1);
  const [endOffset, setEndOffset] = useState(3);
  const [swapOfferText, setSwapOfferText] = useState('');

  useEffect(() => {
    if (!item) return;
    setMode('rent');
    setSwapOfferText('');
    const blocked = new Set(item.unavailableDays || []);
    let firstAvail = 1;
    while (blocked.has(firstAvail) && firstAvail <= 14) {
      firstAvail++;
    }
    const secondAvail =
      !blocked.has(firstAvail + 1) && firstAvail + 1 <= 14
        ? firstAvail + 1
        : firstAvail;
    setStartOffset(firstAvail);
    setEndOffset(secondAvail);
  }, [item]);

  const calendarDays = useMemo(
    () => buildCalendarDays(item?.unavailableDays || []),
    [item]
  );

  if (!item) return null;

  const categoryMeta =
    CATEGORIES.find((c) => c.id === item.category) || CATEGORIES[0];

  const rentalDays = Math.max(1, endOffset - startOffset + 1);
  const rentalSubtotal = item.dailyPrice * rentalDays;
  const platformFee = Math.round(rentalSubtotal * PLATFORM_FEE_RATE);
  const totalDue =
    mode === 'rent'
      ? rentalSubtotal + item.deposit + platformFee
      : item.deposit + platformFee;

  const handleDayClick = (day) => {
    if (day.unavailable) return;

    if (day.offset < startOffset || startOffset !== endOffset) {
      setStartOffset(day.offset);
      setEndOffset(day.offset);
      return;
    }

    const hasBlockedInBetween = calendarDays.some(
      (d) => d.offset >= startOffset && d.offset <= day.offset && d.unavailable
    );
    if (hasBlockedInBetween) {
      setStartOffset(day.offset);
      setEndOffset(day.offset);
    } else {
      setEndOffset(day.offset);
    }
  };

  const applyDurationPreset = (daysCount) => {
    const blocked = new Set(item.unavailableDays || []);
    let candidateStart = startOffset;
    const fits = (start) => {
      if (start + daysCount - 1 > 14) return false;
      for (let i = 0; i < daysCount; i++) {
        if (blocked.has(start + i)) return false;
      }
      return true;
    };
    if (!fits(candidateStart)) {
      for (let s = 1; s <= 14; s++) {
        if (fits(s)) {
          candidateStart = s;
          break;
        }
      }
    }
    if (fits(candidateStart)) {
      setStartOffset(candidateStart);
      setEndOffset(candidateStart + daysCount - 1);
    }
  };

  const startDayObj = calendarDays.find((d) => d.offset === startOffset);
  const endDayObj = calendarDays.find((d) => d.offset === endOffset);

  const mapsUrl = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(
    item.privatePickup?.fullAddress || item.neighborhood
  )}`;

  return (
    <div
      className="fixed inset-0 z-40 flex justify-end bg-slate-950/45 backdrop-blur-xs"
      onClick={onClose}
    >
      <aside
        className="relative flex h-full w-full max-w-xl flex-col bg-white shadow-2xl"
        onClick={(e) => e.stopPropagation()}
        aria-label="Gear details drawer"
      >
        {/* Top Sticky Bar */}
        <div className="flex items-center justify-between border-b border-slate-200 px-5 py-3.5">
          <div className="flex items-center gap-2">
            <span className="rounded-lg bg-slate-100 px-2.5 py-1 text-xs font-semibold text-slate-700">
              {categoryMeta.emoji} {categoryMeta.shortLabel}
            </span>
            <span className="font-mono text-[11px] text-slate-400">
              {item.serialNumber}
            </span>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-xl p-1.5 text-slate-500 transition hover:bg-slate-100 hover:text-slate-900"
            aria-label="Close drawer"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        {/* Scrollable Content */}
        <div className="flex-1 overflow-y-auto px-5 py-5 space-y-6">
          {/* Hero Photo */}
          <div className="relative aspect-[16/10] w-full overflow-hidden rounded-2xl bg-slate-100">
            <img
              src={item.image}
              alt={item.title}
              className="h-full w-full object-cover"
            />
            <div className="absolute bottom-3 left-3 flex flex-wrap gap-2">
              <span className="inline-flex items-center gap-1 rounded-full bg-slate-900/85 px-3 py-1 text-xs font-semibold text-white backdrop-blur-sm">
                <MapPin className="h-3.5 w-3.5 text-orange-400" />
                {item.neighborhood} • {item.distanceKm.toFixed(1)} km away
              </span>
            </div>
          </div>

          {/* Title & Description */}
          <div>
            <div className="mb-2">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-50 px-3 py-1 text-xs font-semibold text-emerald-700 ring-1 ring-emerald-200">
                <ShieldCheck className="h-3.5 w-3.5 text-emerald-600" />
                ✓ Verified Residential Address (Govt ID Authenticated)
              </span>
            </div>
            <h2 className="font-display text-2xl font-extrabold text-slate-900">
              {item.title}
            </h2>
            <p className="mt-1 text-sm font-medium text-slate-500">
              {item.condition}
            </p>
            <p className="mt-3 text-sm leading-relaxed text-slate-700">
              {item.description}
            </p>
          </div>

          {/* Residential Address Protection Banner OR Unlocked Pickup Pass */}
          {isUnlocked ? (
            <div className="overflow-hidden rounded-2xl border-2 border-emerald-400 bg-gradient-to-br from-emerald-50 via-white to-emerald-50/40 shadow-sm">
              <div className="flex items-center justify-between border-b border-emerald-200/80 bg-emerald-600 px-4 py-2.5 text-white">
                <div className="flex items-center gap-2">
                  <Ticket className="h-4 w-4" />
                  <span className="font-display text-xs font-extrabold uppercase tracking-wider">
                    Pickup Pass Unlocked
                  </span>
                </div>
                <span className="inline-flex items-center gap-1 rounded-full bg-white/20 px-2 py-0.5 font-mono text-[10px] font-bold">
                  <Unlock className="h-3 w-3" />
                  Escrow Authorized
                </span>
              </div>

              <div className="p-4 space-y-3">
                <div>
                  <p className="text-[11px] font-bold uppercase tracking-wider text-emerald-800">
                    Exact Pickup Door No. &amp; Street Address
                  </p>
                  <p className="mt-1 text-sm font-bold text-slate-900">
                    {item.privatePickup?.fullAddress}
                  </p>
                  {item.privatePickup?.landmark && (
                    <p className="mt-0.5 text-xs text-slate-600">
                      Landmark: {item.privatePickup.landmark}
                    </p>
                  )}
                </div>

                <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-emerald-200 bg-white px-3.5 py-2.5">
                  <div>
                    <p className="text-[10px] font-semibold uppercase tracking-wider text-slate-400">
                      Lender Verified Phone
                    </p>
                    <a
                      href={`tel:${item.privatePickup?.phone}`}
                      className="inline-flex items-center gap-1.5 font-mono text-sm font-bold text-slate-900 hover:text-emerald-700"
                    >
                      <Phone className="h-3.5 w-3.5 text-emerald-600" />
                      <span>{item.privatePickup?.phone}</span>
                    </a>
                  </div>

                  <a
                    href={mapsUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1.5 rounded-xl bg-slate-900 px-3.5 py-2 text-xs font-semibold text-white transition hover:bg-emerald-700"
                  >
                    <Navigation className="h-3.5 w-3.5" />
                    <span>Open in Google Maps</span>
                  </a>
                </div>

                <div className="flex items-center justify-between text-[11px] text-emerald-900 pt-1">
                  <span>
                    Pass valid for{' '}
                    <strong>
                      {startDayObj?.monthShort} {startDayObj?.dayNum} –{' '}
                      {endDayObj?.monthShort} {endDayObj?.dayNum}
                    </strong>
                  </span>
                  <span className="font-mono font-semibold">
                    Deposit Held: ₹{item.deposit.toLocaleString('en-IN')}
                  </span>
                </div>
              </div>
            </div>
          ) : (
            <div className="rounded-2xl border border-slate-200 bg-slate-900 p-4 text-white">
              <div className="flex items-start gap-3">
                <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-emerald-500/20 text-emerald-400 ring-1 ring-emerald-400/30">
                  <Lock className="h-4 w-4" />
                </div>
                <div>
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-xs font-bold text-white">
                      Residential Address Protected
                    </span>
                    <span className="rounded-full bg-white/10 px-2 py-0.5 font-mono text-[10px] text-slate-300">
                      Public Zone: {item.neighborhood}
                    </span>
                  </div>
                  <p className="mt-1.5 text-xs leading-relaxed text-slate-300">
                    To protect neighborhood privacy, the lender&apos;s exact
                    flat/door number and street address unlock immediately once
                    your rental deposit is authorized in escrow.
                  </p>
                </div>
              </div>
            </div>
          )}

          {/* Technical Spec Tags */}
          <div>
            <h3 className="text-xs font-bold uppercase tracking-wider text-slate-400">
              Technical Specs
            </h3>
            <div className="mt-2 flex flex-wrap gap-2">
              {item.specs.map((spec) => (
                <span
                  key={spec}
                  className="rounded-lg border border-slate-200 bg-slate-50 px-2.5 py-1 font-mono text-xs font-medium text-slate-800"
                >
                  {spec}
                </span>
              ))}
            </div>
          </div>

          {/* Included in Box */}
          <div className="rounded-2xl border border-slate-200/80 bg-[#F8F7F4] p-4">
            <div className="flex items-center gap-2 text-xs font-bold uppercase tracking-wider text-slate-600">
              <PackageCheck className="h-4 w-4 text-orange-600" />
              <span>Included in Handover Kit</span>
            </div>
            <ul className="mt-2.5 grid gap-1.5 sm:grid-cols-2">
              {item.includedItems.map((kit) => (
                <li
                  key={kit}
                  className="flex items-start gap-2 text-xs text-slate-700"
                >
                  <CheckCircle2 className="mt-0.5 h-3.5 w-3.5 shrink-0 text-emerald-600" />
                  <span>{kit}</span>
                </li>
              ))}
            </ul>
          </div>

          {/* Owner Trust Card */}
          <div className="rounded-2xl border border-slate-200 p-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <div className="flex h-11 w-11 items-center justify-center rounded-full bg-slate-900 font-display text-sm font-bold text-white">
                  {item.owner.name
                    .split(' ')
                    .map((n) => n[0])
                    .join('')}
                </div>
                <div>
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="font-semibold text-sm text-slate-900">
                      {item.owner.name}
                    </span>
                    <span className="inline-flex items-center gap-1 rounded-full bg-emerald-50 px-2 py-0.5 text-[11px] font-semibold text-emerald-700 ring-1 ring-emerald-200">
                      <ShieldCheck className="h-3 w-3" />
                      Govt ID Verified ✓
                    </span>
                  </div>
                  <div className="mt-0.5 flex flex-wrap items-center gap-3 text-xs text-slate-500">
                    <span className="inline-flex items-center gap-1 font-semibold text-slate-700">
                      <Star className="h-3 w-3 fill-amber-400 text-amber-400" />
                      {item.owner.rating.toFixed(1)} ({item.owner.handovers}{' '}
                      handovers)
                    </span>
                    <span className="inline-flex items-center gap-1">
                      <Clock className="h-3 w-3" />
                      Replies {item.owner.responseTime}
                    </span>
                  </div>
                </div>
              </div>
            </div>

            {item.swapOpen && item.swapWishlist && (
              <div className="mt-3 flex items-center gap-2 rounded-xl bg-amber-50/80 px-3 py-2 text-xs text-amber-900 ring-1 ring-amber-200/70">
                <Repeat className="h-3.5 w-3.5 shrink-0 text-amber-600" />
                <span>
                  <strong>Open to Swap:</strong> Looking for{' '}
                  {item.swapWishlist}
                </span>
              </div>
            )}
          </div>

          {/* Rent vs Swap Toggle */}
          {item.swapOpen && (
            <div className="grid grid-cols-2 rounded-xl bg-slate-100 p-1">
              <button
                type="button"
                onClick={() => setMode('rent')}
                className={`rounded-lg py-2 text-xs font-semibold transition ${
                  mode === 'rent'
                    ? 'bg-white text-slate-900 shadow-xs'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                Rent with Escrow
              </button>
              <button
                type="button"
                onClick={() => setMode('swap')}
                className={`inline-flex items-center justify-center gap-1.5 rounded-lg py-2 text-xs font-semibold transition ${
                  mode === 'swap'
                    ? 'bg-white text-slate-900 shadow-xs'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                <Repeat className="h-3.5 w-3.5 text-amber-600" />
                <span>Propose Gear Swap</span>
              </button>
            </div>
          )}

          {/* Rental Calendar Date Selector */}
          <div className="rounded-2xl border border-slate-200 p-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex items-center gap-2">
                <Calendar className="h-4 w-4 text-orange-600" />
                <h3 className="text-sm font-bold text-slate-900">
                  Select Pickup &amp; Return Dates
                </h3>
              </div>
              <div className="flex items-center gap-1.5">
                {[
                  { label: '2d', count: 2 },
                  { label: '3d', count: 3 },
                  { label: '5d', count: 5 },
                ].map((preset) => (
                  <button
                    key={preset.label}
                    type="button"
                    onClick={() => applyDurationPreset(preset.count)}
                    className={`rounded-lg px-2 py-1 font-mono text-[11px] font-semibold transition ${
                      rentalDays === preset.count
                        ? 'bg-slate-900 text-white'
                        : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                    }`}
                  >
                    {preset.label}
                  </button>
                ))}
              </div>
            </div>

            <div className="mt-3 grid grid-cols-7 gap-1.5">
              {calendarDays.map((day) => {
                const isSelectedStart = day.offset === startOffset;
                const isSelectedEnd = day.offset === endOffset;
                const isInRange =
                  day.offset > startOffset && day.offset < endOffset;

                return (
                  <button
                    key={day.offset}
                    type="button"
                    disabled={day.unavailable}
                    onClick={() => handleDayClick(day)}
                    className={`flex flex-col items-center rounded-xl py-2 text-center transition ${
                      day.unavailable
                        ? 'cursor-not-allowed bg-slate-100 text-slate-300 line-through'
                        : isSelectedStart || isSelectedEnd
                        ? 'bg-orange-600 text-white shadow-xs'
                        : isInRange
                        ? 'bg-orange-100 text-orange-900'
                        : 'border border-slate-200/80 bg-white text-slate-700 hover:border-orange-300 hover:bg-orange-50/50'
                    }`}
                  >
                    <span className="text-[10px] uppercase opacity-75">
                      {day.weekday}
                    </span>
                    <span className="font-mono text-xs font-bold">
                      {day.dayNum}
                    </span>
                  </button>
                );
              })}
            </div>

            <div className="mt-3 flex items-center justify-between text-xs text-slate-500">
              <span>
                Selected:{' '}
                <strong className="text-slate-800">
                  {startDayObj?.monthShort} {startDayObj?.dayNum} –{' '}
                  {endDayObj?.monthShort} {endDayObj?.dayNum}
                </strong>{' '}
                ({rentalDays} {rentalDays === 1 ? 'day' : 'days'})
              </span>
              <span className="text-[11px] text-slate-400">
                Strikethrough = booked
              </span>
            </div>
          </div>

          {/* Swap Offer Input if Swap Mode */}
          {mode === 'swap' && (
            <div className="rounded-2xl border border-amber-200 bg-amber-50/60 p-4">
              <label className="block text-xs font-bold text-amber-950">
                What gear are you offering in exchange?
              </label>
              <input
                type="text"
                value={swapOfferText}
                onChange={(e) => setSwapOfferText(e.target.value)}
                placeholder={`e.g., ${item.swapWishlist || 'Equal value hobby gear'}`}
                className="mt-2 w-full rounded-xl border border-amber-200 bg-white px-3.5 py-2 text-sm text-slate-900 focus:border-orange-400 focus:outline-none"
              />
              <p className="mt-2 text-[11px] text-amber-800">
                Refundable escrow deposit still secures the residential Pickup
                Pass and is released right after handover return.
              </p>
            </div>
          )}

          {/* Price Breakdown */}
          <div className="rounded-2xl border border-slate-200 bg-[#F8F7F4] p-4 space-y-2.5">
            <h3 className="text-xs font-bold uppercase tracking-wider text-slate-500">
              Transparent Price Breakdown
            </h3>

            {mode === 'rent' ? (
              <div className="flex items-center justify-between text-sm text-slate-700">
                <span>
                  Rental total (₹{item.dailyPrice.toLocaleString('en-IN')} ×{' '}
                  {rentalDays} {rentalDays === 1 ? 'day' : 'days'})
                </span>
                <span className="font-mono font-semibold">
                  ₹{rentalSubtotal.toLocaleString('en-IN')}
                </span>
              </div>
            ) : (
              <div className="flex items-center justify-between text-sm text-amber-800">
                <span>Peer-to-Peer Gear Swap</span>
                <span className="font-mono font-semibold">₹0 rental</span>
              </div>
            )}

            <div className="flex items-center justify-between text-sm text-emerald-700">
              <span className="inline-flex items-center gap-1">
                Refundable security deposit (Escrow)
                <span
                  title="Held in UPI escrow and auto-refunded within 2 hours of return check-out"
                  className="cursor-help text-emerald-600"
                >
                  <Info className="h-3.5 w-3.5" />
                </span>
              </span>
              <span className="font-mono font-semibold">
                ₹{item.deposit.toLocaleString('en-IN')}
              </span>
            </div>

            <div className="flex items-center justify-between text-sm text-slate-600">
              <span>Platform &amp; Escrow protection fee (6%)</span>
              <span className="font-mono font-semibold">
                ₹{platformFee.toLocaleString('en-IN')}
              </span>
            </div>

            <div className="border-t border-slate-200 pt-2.5 flex items-center justify-between">
              <span className="text-sm font-bold text-slate-900">
                Escrow Authorization Total
              </span>
              <span className="font-display text-xl font-extrabold text-slate-900">
                ₹{totalDue.toLocaleString('en-IN')}
              </span>
            </div>
          </div>
        </div>

        {/* Bottom Action Footer */}
        <div className="border-t border-slate-200 bg-white px-5 py-3.5 flex flex-col gap-2 sm:flex-row">
          <button
            type="button"
            onClick={() => onStartCheckIn(item)}
            className="inline-flex flex-1 items-center justify-center gap-2 rounded-xl border border-slate-300 bg-white px-4 py-2.5 text-sm font-semibold text-slate-800 transition hover:border-orange-400 hover:bg-orange-50/60 hover:text-orange-800"
          >
            <Camera className="h-4 w-4 text-orange-600" />
            <span>Start Handover Check-In</span>
          </button>

          {isUnlocked ? (
            <button
              type="button"
              disabled
              className="inline-flex flex-1 items-center justify-center gap-2 rounded-xl bg-emerald-600 px-4 py-2.5 text-sm font-semibold text-white"
            >
              <Unlock className="h-4 w-4" />
              <span>Pickup Pass Unlocked ✓</span>
            </button>
          ) : (
            <button
              type="button"
              onClick={() => onAuthorizeEscrow(item.id)}
              className="inline-flex flex-1 items-center justify-center gap-2 rounded-xl bg-orange-600 px-4 py-2.5 text-sm font-semibold text-white shadow-sm shadow-orange-600/20 transition hover:bg-orange-700"
            >
              <ShieldCheck className="h-4 w-4" />
              <span>Confirm &amp; Authorize Escrow Deposit</span>
            </button>
          )}
        </div>
      </aside>
    </div>
  );
}
