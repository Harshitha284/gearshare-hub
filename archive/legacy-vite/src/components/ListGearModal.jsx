import { useState } from 'react';
import { X, Plus, ShieldCheck, Repeat, Image as ImageIcon } from 'lucide-react';
import { CATEGORIES, CATEGORY_FILTERS, NEIGHBORHOODS } from '../data/mockGear';

const PRESET_IMAGES = {
  camera:
    'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?auto=format&fit=crop&w=1000&q=80',
  camping:
    'https://images.unsplash.com/photo-1478131143081-80f7f84ca84d?auto=format&fit=crop&w=1000&q=80',
  boardgames:
    'https://images.unsplash.com/photo-1585504198199-20277593b94f?auto=format&fit=crop&w=1000&q=80',
  audio:
    'https://images.unsplash.com/photo-1514320291840-2e0a9bf2a9ae?auto=format&fit=crop&w=1000&q=80',
};

export default function ListGearModal({ isOpen, onClose, onAddListing }) {
  const [category, setCategory] = useState('camera');
  const [title, setTitle] = useState('');
  const [subtitle, setSubtitle] = useState('');
  const [dailyPrice, setDailyPrice] = useState('750');
  const [deposit, setDeposit] = useState('3500');
  const [neighborhood, setNeighborhood] = useState('Koramangala 1st Block');
  const [privateAddress, setPrivateAddress] = useState(
    '#28, 4th Cross, 2nd Main, Koramangala 1st Block, Bengaluru 560034'
  );
  const [hub, setHub] = useState('blr-south');
  const [swapOpen, setSwapOpen] = useState(true);
  const [swapWishlist, setSwapWishlist] = useState('');
  const [specsText, setSpecsText] = useState('');
  const [imageUrl, setImageUrl] = useState('');
  const [attributes, setAttributes] = useState({
    mount: 'Nikon Z',
    type: 'Zoom Lens',
  });

  if (!isOpen) return null;

  const filterGroups = CATEGORY_FILTERS[category] || [];

  const handleCategoryChange = (nextCat) => {
    setCategory(nextCat);
    const nextGroups = CATEGORY_FILTERS[nextCat] || [];
    const defaults = {};
    nextGroups.forEach((g) => {
      defaults[g.key] = g.options[0];
    });
    setAttributes(defaults);
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!title.trim()) return;

    const attrTags = Object.values(attributes).filter(Boolean);
    const customSpecs = specsText
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    const mergedSpecs = Array.from(new Set([...attrTags, ...customSpecs]));

    const newItem = {
      id: `gear-custom-${Date.now()}`,
      category,
      title: title.trim(),
      subtitle: subtitle.trim() || 'Community-listed hobby gear',
      image: imageUrl.trim() || PRESET_IMAGES[category],
      dailyPrice: Math.max(50, Number(dailyPrice) || 500),
      deposit: Math.max(0, Number(deposit) || 2000),
      distanceKm: 0.7,
      neighborhood: neighborhood.trim() || 'Bangalore South',
      hub,
      privatePickup: {
        fullAddress:
          privateAddress.trim() ||
          `#14, 3rd Cross, ${neighborhood.trim() || 'Koramangala'}, Bengaluru 560034`,
        phone: '+91 98450 99120',
        landmark: 'Shared only after escrow deposit unlock',
      },
      owner: {
        name: 'You (Verified Member)',
        handle: '@you.gearshare',
        verified: true,
        addressVerified: true,
        rating: 5.0,
        handovers: 1,
        responseTime: 'Instant',
      },
      swapOpen,
      swapWishlist: swapOpen ? swapWishlist.trim() : '',
      specs: mergedSpecs.length > 0 ? mergedSpecs : ['Verified Gear'],
      attributes,
      serialNumber: `SN-USR-${Math.floor(10000 + Math.random() * 89999)}`,
      condition: 'Newly Listed • Ready for Handover',
      includedItems: [
        title.trim(),
        'Protective Case / Bag',
        '4-Step Handover Check-In Eligible',
      ],
      description:
        subtitle.trim() ||
        'Listed directly by a verified local community member for peer-to-peer rental or swap.',
      unavailableDays: [],
    };

    onAddListing(newItem);
    setTitle('');
    setSubtitle('');
    setSwapWishlist('');
    setSpecsText('');
    setImageUrl('');
    onClose();
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/55 p-4 backdrop-blur-xs"
      onClick={onClose}
    >
      <div
        className="flex max-h-[90vh] w-full max-w-xl flex-col overflow-hidden rounded-3xl bg-white shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Header */}
        <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
          <div>
            <h2 className="font-display text-lg font-extrabold text-slate-900">
              List Your Hobby Gear
            </h2>
            <p className="text-xs text-slate-500">
              Earn from idle gear or swap with verified neighbors nearby.
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-xl p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        {/* Form Body */}
        <form onSubmit={handleSubmit} className="flex-1 overflow-y-auto p-6 space-y-4">
          {/* Category Pills */}
          <div>
            <label className="mb-1.5 block text-xs font-semibold text-slate-700">
              Category *
            </label>
            <div className="grid grid-cols-2 gap-2">
              {CATEGORIES.filter((c) => c.id !== 'all').map((c) => (
                <button
                  key={c.id}
                  type="button"
                  onClick={() => handleCategoryChange(c.id)}
                  className={`flex items-center gap-2 rounded-xl px-3 py-2 text-left text-xs font-semibold transition ${
                    category === c.id
                      ? 'bg-slate-900 text-white'
                      : 'border border-slate-200 bg-slate-50 text-slate-700 hover:bg-white'
                  }`}
                >
                  <span>{c.emoji}</span>
                  <span className="truncate">{c.label}</span>
                </button>
              ))}
            </div>
          </div>

          {/* Dynamic Category Attributes */}
          {filterGroups.length > 0 && (
            <div className="grid gap-3 rounded-2xl border border-slate-200/80 bg-[#F8F7F4] p-3.5 sm:grid-cols-2">
              {filterGroups.map((group) => (
                <div key={group.key}>
                  <label className="mb-1 block text-[11px] font-semibold uppercase tracking-wider text-slate-500">
                    {group.label}
                  </label>
                  <select
                    value={attributes[group.key] || group.options[0]}
                    onChange={(e) =>
                      setAttributes((prev) => ({
                        ...prev,
                        [group.key]: e.target.value,
                      }))
                    }
                    className="w-full rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs font-medium text-slate-800 focus:border-orange-400 focus:outline-none"
                  >
                    {group.options.map((opt) => (
                      <option key={opt} value={opt}>
                        {opt}
                      </option>
                    ))}
                  </select>
                </div>
              ))}
            </div>
          )}

          {/* Title & Subtitle */}
          <div>
            <label className="mb-1 block text-xs font-semibold text-slate-700">
              Gear Title *
            </label>
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="e.g., Nikon Z6 II + 24-70mm f/4 S"
              className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2.5 text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-semibold text-slate-700">
              Short Highlight / Condition
            </label>
            <input
              type="text"
              value={subtitle}
              onChange={(e) => setSubtitle(e.target.value)}
              placeholder="e.g., Mint condition • Includes 2 batteries & ND filter"
              className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2 text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
            />
          </div>

          {/* Pricing & Location */}
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Daily Rental (₹ INR) *
              </label>
              <input
                type="number"
                required
                min="50"
                value={dailyPrice}
                onChange={(e) => setDailyPrice(e.target.value)}
                className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2 font-mono text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Refundable Deposit (₹ INR) *
              </label>
              <input
                type="number"
                required
                min="0"
                value={deposit}
                onChange={(e) => setDeposit(e.target.value)}
                className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2 font-mono text-sm text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Hub Zone
              </label>
              <select
                value={hub}
                onChange={(e) => setHub(e.target.value)}
                className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3 py-2 text-xs font-medium text-slate-800 focus:border-orange-400 focus:bg-white focus:outline-none"
              >
                {NEIGHBORHOODS.map((n) => (
                  <option key={n.id} value={n.id}>
                    {n.label}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Public Locality (Shown on Card)
              </label>
              <input
                type="text"
                value={neighborhood}
                onChange={(e) => setNeighborhood(e.target.value)}
                className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2 text-xs text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
              />
            </div>

            <div className="col-span-2">
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Private Door No. &amp; Street (Hidden until Escrow Unlock)
              </label>
              <input
                type="text"
                value={privateAddress}
                onChange={(e) => setPrivateAddress(e.target.value)}
                className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2 text-xs text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
              />
            </div>
          </div>

          {/* Tech Spec Tags & Photo URL */}
          <div className="grid gap-3 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">
                Extra Spec Tags (comma-separated)
              </label>
              <input
                type="text"
                value={specsText}
                onChange={(e) => setSpecsText(e.target.value)}
                placeholder="4K 60p, Weather Sealed"
                className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3 py-2 text-xs text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 flex items-center gap-1 text-xs font-semibold text-slate-700">
                <ImageIcon className="h-3.5 w-3.5 text-slate-400" />
                <span>Photo URL (optional)</span>
              </label>
              <input
                type="url"
                value={imageUrl}
                onChange={(e) => setImageUrl(e.target.value)}
                placeholder="Uses category photo if blank"
                className="w-full rounded-xl border border-slate-200 bg-slate-50/70 px-3 py-2 text-xs text-slate-900 focus:border-orange-400 focus:bg-white focus:outline-none"
              />
            </div>
          </div>

          {/* Swap Toggle */}
          <div className="rounded-2xl border border-amber-200/80 bg-amber-50/60 p-3.5 space-y-2.5">
            <label className="flex items-center justify-between cursor-pointer">
              <span className="inline-flex items-center gap-2 text-xs font-bold text-amber-950">
                <Repeat className="h-4 w-4 text-amber-600" />
                Open to Peer-to-Peer Gear Swap
              </span>
              <input
                type="checkbox"
                checked={swapOpen}
                onChange={(e) => setSwapOpen(e.target.checked)}
                className="h-4 w-4 rounded border-amber-300 text-orange-600 focus:ring-orange-500"
              />
            </label>
            {swapOpen && (
              <input
                type="text"
                value={swapWishlist}
                onChange={(e) => setSwapWishlist(e.target.value)}
                placeholder="What would you swap for? (e.g., DJI Mini 4 Pro or Analog Synth)"
                className="w-full rounded-xl border border-amber-200 bg-white px-3 py-2 text-xs text-slate-900 focus:border-orange-400 focus:outline-none"
              />
            )}
          </div>

          <div className="flex items-center justify-between pt-2">
            <span className="inline-flex items-center gap-1.5 text-xs font-medium text-emerald-700">
              <ShieldCheck className="h-4 w-4" />
              Govt ID Verified badge active
            </span>
            <button
              type="submit"
              className="inline-flex items-center gap-1.5 rounded-xl bg-orange-600 px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-orange-700"
            >
              <Plus className="h-4 w-4" />
              <span>Publish Listing</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
