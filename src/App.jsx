import { useState, useMemo } from 'react';
import {
  ShieldCheck,
  Repeat,
  Camera,
  ArrowUpDown,
  Sparkles,
  X,
} from 'lucide-react';
import {
  INITIAL_GEAR_LISTINGS,
  INITIAL_BOUNTIES,
  CATEGORIES,
  NEIGHBORHOODS,
} from './data/mockGear';
import HeaderBar from './components/HeaderBar';
import CategoryFilterBar from './components/CategoryFilterBar';
import GearCard from './components/GearCard';
import ItemDetailsDrawer from './components/ItemDetailsDrawer';
import HandoverCheckInModal from './components/HandoverCheckInModal';
import ListGearModal from './components/ListGearModal';
import ZeroResultsBounty from './components/ZeroResultsBounty';
import FeedbackWidget from './components/FeedbackWidget';

export default function App() {
  const [listings, setListings] = useState(INITIAL_GEAR_LISTINGS);
  const [bounties, setBounties] = useState(INITIAL_BOUNTIES);

  // Location & Search State
  const [selectedHub, setSelectedHub] = useState('blr-south');
  const [radiusKm, setRadiusKm] = useState(5);
  const [searchQuery, setSearchQuery] = useState('');
  const [onlySwap, setOnlySwap] = useState(false);
  const [maxPrice, setMaxPrice] = useState(null);

  // Category & Dynamic Filter State
  const [activeCategory, setActiveCategory] = useState('all');
  const [dynamicFilters, setDynamicFilters] = useState({});
  const [sortBy, setSortBy] = useState('distance'); // 'distance' | 'price-asc' | 'rating'

  // Modals & Drawers
  const [selectedItem, setSelectedItem] = useState(null);
  const [checkInItem, setCheckInItem] = useState(null);
  const [listModalOpen, setListModalOpen] = useState(false);
  const [bountyModalOpen, setBountyModalOpen] = useState(false);
  const [unlockedItemIds, setUnlockedItemIds] = useState(() => new Set());

  const handleAuthorizeEscrow = (itemId) => {
    setUnlockedItemIds((prev) => {
      const next = new Set(prev);
      next.add(itemId);
      return next;
    });
  };

  const handleSelectCategory = (catId) => {
    setActiveCategory(catId);
    setDynamicFilters({});
  };

  const handleChangeDynamicFilter = (key, value) => {
    setDynamicFilters((prev) => {
      const next = { ...prev };
      if (!value) {
        delete next[key];
      } else {
        next[key] = value;
      }
      return next;
    });
  };

  const handleResetAllFilters = () => {
    setSearchQuery('');
    setOnlySwap(false);
    setMaxPrice(null);
    setDynamicFilters({});
    setRadiusKm(10);
  };

  // Compute effective distance relative to chosen hub so switching hubs feels alive
  const hubAdjustedListings = useMemo(() => {
    return listings.map((item) => {
      const sameHub = item.hub === selectedHub;
      const adjustedDistance = sameHub
        ? item.distanceKm
        : Number((item.distanceKm + 2.4).toFixed(1));
      return { ...item, distanceKm: adjustedDistance };
    });
  }, [listings, selectedHub]);

  // Base filtered (search, radius, swap, price) used for category badge counts
  const baseFiltered = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return hubAdjustedListings.filter((item) => {
      if (item.distanceKm > radiusKm) return false;
      if (onlySwap && !item.swapOpen) return false;
      if (maxPrice !== null && item.dailyPrice > maxPrice) return false;
      if (q) {
        const haystack = [
          item.title,
          item.subtitle,
          item.neighborhood,
          item.owner.name,
          item.description,
          ...item.specs,
        ]
          .join(' ')
          .toLowerCase();
        if (!haystack.includes(q)) return false;
      }
      return true;
    });
  }, [hubAdjustedListings, radiusKm, onlySwap, maxPrice, searchQuery]);

  const categoryCounts = useMemo(() => {
    const counts = { all: baseFiltered.length };
    CATEGORIES.forEach((c) => {
      if (c.id !== 'all') {
        counts[c.id] = baseFiltered.filter((i) => i.category === c.id).length;
      }
    });
    return counts;
  }, [baseFiltered]);

  // Final filtered + sorted listings
  const visibleListings = useMemo(() => {
    const filtered = baseFiltered.filter((item) => {
      if (activeCategory !== 'all' && item.category !== activeCategory) {
        return false;
      }
      for (const [key, val] of Object.entries(dynamicFilters)) {
        if (val && item.attributes?.[key] !== val) {
          return false;
        }
      }
      return true;
    });

    return [...filtered].sort((a, b) => {
      if (sortBy === 'price-asc') return a.dailyPrice - b.dailyPrice;
      if (sortBy === 'rating') return b.owner.rating - a.owner.rating;
      return a.distanceKm - b.distanceKm;
    });
  }, [baseFiltered, activeCategory, dynamicFilters, sortBy]);

  const hasActiveFilters =
    Boolean(searchQuery.trim()) ||
    onlySwap ||
    maxPrice !== null ||
    Object.keys(dynamicFilters).length > 0;

  const currentHubObj =
    NEIGHBORHOODS.find((n) => n.id === selectedHub) || NEIGHBORHOODS[0];

  const handleAddListing = (newItem) => {
    setListings((prev) => [newItem, ...prev]);
    setActiveCategory(newItem.category);
    setDynamicFilters({});
  };

  const handleAddBounty = (newBounty) => {
    setBounties((prev) => [newBounty, ...prev]);
  };

  return (
    <div className="min-h-screen flex flex-col bg-[#F7F6F2] text-slate-900">
      <HeaderBar
        selectedHub={selectedHub}
        onSelectHub={setSelectedHub}
        radiusKm={radiusKm}
        onSelectRadius={setRadiusKm}
        searchQuery={searchQuery}
        onSearchChange={setSearchQuery}
        onlySwap={onlySwap}
        onToggleOnlySwap={setOnlySwap}
        maxPrice={maxPrice}
        onSetMaxPrice={setMaxPrice}
        onOpenListModal={() => setListModalOpen(true)}
        onOpenBountyModal={() => setBountyModalOpen(true)}
        bountyCount={bounties.length}
      />

      <CategoryFilterBar
        activeCategory={activeCategory}
        onSelectCategory={handleSelectCategory}
        dynamicFilters={dynamicFilters}
        onChangeDynamicFilter={handleChangeDynamicFilter}
        onResetAllFilters={handleResetAllFilters}
        categoryCounts={categoryCounts}
        hasActiveFilters={hasActiveFilters}
      />

      <main className="mx-auto w-full max-w-7xl flex-1 px-4 py-6 sm:px-6 lg:px-8">
        {/* Trust Banner & Sort Controls */}
        <div className="mb-6 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <h1 className="font-display text-xl font-extrabold text-slate-900 sm:text-2xl">
                {CATEGORIES.find((c) => c.id === activeCategory)?.label ||
                  'All Gear'}
              </h1>
              <span className="rounded-full bg-slate-200/80 px-2.5 py-0.5 font-mono text-xs font-semibold text-slate-700">
                {visibleListings.length}{' '}
                {visibleListings.length === 1 ? 'listing' : 'listings'}
              </span>
            </div>
            <p className="mt-0.5 text-xs text-slate-500">
              Showing verified hobby gear within {radiusKm} km of{' '}
              <span className="font-semibold text-slate-700">
                {currentHubObj.label}
              </span>
            </p>
          </div>

          <div className="flex flex-wrap items-center gap-2.5">
            {/* Protocol Badges */}
            <div className="hidden items-center gap-3 rounded-xl border border-slate-200/80 bg-white px-3 py-1.5 text-[11px] font-medium text-slate-600 xl:flex">
              <span className="inline-flex items-center gap-1 text-emerald-700 font-semibold">
                <ShieldCheck className="h-3.5 w-3.5" />
                Govt ID Escrow
              </span>
              <span className="text-slate-300">|</span>
              <span className="inline-flex items-center gap-1">
                <Camera className="h-3.5 w-3.5 text-orange-600" />
                4-Step Handover Log
              </span>
              <span className="text-slate-300">|</span>
              <span className="inline-flex items-center gap-1">
                <Repeat className="h-3.5 w-3.5 text-amber-600" />
                Swap Supported
              </span>
            </div>

            {/* Sort Select */}
            <div className="inline-flex items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs">
              <ArrowUpDown className="h-3.5 w-3.5 text-slate-400" />
              <select
                value={sortBy}
                onChange={(e) => setSortBy(e.target.value)}
                aria-label="Sort gear listings"
                className="bg-transparent font-semibold text-slate-800 focus:outline-none"
              >
                <option value="distance">Nearest first</option>
                <option value="price-asc">Price: Low to High</option>
                <option value="rating">Top Rated Owners</option>
              </select>
            </div>
          </div>
        </div>

        {/* Marketplace Grid OR Zero-Results Bounty Form */}
        {visibleListings.length > 0 ? (
          <>
            <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
              {visibleListings.map((item) => (
                <GearCard
                  key={item.id}
                  item={item}
                  isUnlocked={unlockedItemIds.has(item.id)}
                  onSelect={(gear) => setSelectedItem(gear)}
                />
              ))}
            </div>

            {/* Subtle Community Bounty Strip below grid */}
            <div className="mt-10 flex flex-col items-start justify-between gap-4 rounded-2xl border border-slate-200/80 bg-white p-5 sm:flex-row sm:items-center">
              <div className="flex items-start gap-3">
                <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-amber-50 text-amber-600 ring-1 ring-amber-200/70">
                  <Sparkles className="h-5 w-5" />
                </div>
                <div>
                  <h2 className="font-display text-sm font-bold text-slate-900">
                    Looking for something specific that isn&apos;t listed yet?
                  </h2>
                  <p className="text-xs text-slate-500">
                    Post a Gear Bounty to ping verified owners nearby with your
                    daily budget and dates.
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setBountyModalOpen(true)}
                className="shrink-0 rounded-xl bg-slate-900 px-4 py-2 text-xs font-semibold text-white transition hover:bg-orange-600"
              >
                Request Gear Bounty ({bounties.length} Active)
              </button>
            </div>
          </>
        ) : (
          <ZeroResultsBounty
            searchQuery={searchQuery}
            activeCategory={activeCategory}
            onResetFilters={handleResetAllFilters}
            bounties={bounties}
            onAddBounty={handleAddBounty}
          />
        )}
      </main>

      {/* Footer */}
      <footer className="border-t border-slate-200/80 bg-white py-5">
        <div className="mx-auto flex max-w-7xl flex-col items-center justify-between gap-2 px-4 text-xs text-slate-500 sm:flex-row sm:px-6 lg:px-8">
          <p>
            <strong className="text-slate-800">GearShare</strong> — Niche Hobby
            Rental &amp; Swap Hub • Peer-to-Peer Escrow &amp; 4-Step Handover
            Verification
          </p>
          <p className="font-mono text-[11px] text-slate-400">
            All deposits held in refundable UPI escrow • Govt ID Verified Owners
          </p>
        </div>
      </footer>

      {/* Item Details Drawer */}
      <ItemDetailsDrawer
        item={selectedItem}
        isUnlocked={selectedItem ? unlockedItemIds.has(selectedItem.id) : false}
        onAuthorizeEscrow={handleAuthorizeEscrow}
        onClose={() => setSelectedItem(null)}
        onStartCheckIn={(item) => setCheckInItem(item)}
      />

      {/* 4-Step Handover Check-In Modal */}
      <HandoverCheckInModal
        item={checkInItem}
        onClose={() => setCheckInItem(null)}
      />

      {/* List Your Gear Modal */}
      <ListGearModal
        isOpen={listModalOpen}
        onClose={() => setListModalOpen(false)}
        onAddListing={handleAddListing}
      />

      {/* Standalone Bounty Modal when triggered from header/banner */}
      {bountyModalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/55 p-4 backdrop-blur-xs"
          onClick={() => setBountyModalOpen(false)}
        >
          <div
            className="relative max-h-[90vh] w-full max-w-4xl overflow-y-auto rounded-3xl"
            onClick={(e) => e.stopPropagation()}
          >
            <button
              type="button"
              onClick={() => setBountyModalOpen(false)}
              className="absolute right-4 top-4 z-10 rounded-xl bg-slate-100 p-1.5 text-slate-600 hover:bg-slate-200"
              aria-label="Close bounty modal"
            >
              <X className="h-5 w-5" />
            </button>
            <ZeroResultsBounty
              searchQuery={searchQuery}
              activeCategory={activeCategory}
              onResetFilters={() => {
                handleResetAllFilters();
                setBountyModalOpen(false);
              }}
              bounties={bounties}
              onAddBounty={handleAddBounty}
              compactMode
            />
          </div>
        </div>
      )}

      {/* Floating Quick Feedback / Report Bug Widget */}
      <FeedbackWidget />
    </div>
  );
}
