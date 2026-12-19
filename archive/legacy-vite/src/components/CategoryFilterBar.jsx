import { SlidersHorizontal, RotateCcw } from 'lucide-react';
import { CATEGORIES, CATEGORY_FILTERS } from '../data/mockGear';

export default function CategoryFilterBar({
  activeCategory,
  onSelectCategory,
  dynamicFilters,
  onChangeDynamicFilter,
  onResetAllFilters,
  categoryCounts,
  hasActiveFilters,
}) {
  const filterGroups =
    activeCategory !== 'all' ? CATEGORY_FILTERS[activeCategory] || [] : [];

  return (
    <section className="border-b border-slate-200/80 bg-white">
      <div className="mx-auto max-w-7xl px-4 py-3.5 sm:px-6 lg:px-8">
        {/* Category Tabs */}
        <div className="no-scrollbar flex items-center gap-2 overflow-x-auto pb-1">
          {CATEGORIES.map((cat) => {
            const isActive = activeCategory === cat.id;
            const count = categoryCounts[cat.id] ?? 0;

            return (
              <button
                key={cat.id}
                type="button"
                onClick={() => onSelectCategory(cat.id)}
                className={`group flex shrink-0 items-center gap-2 rounded-xl px-3.5 py-2.5 text-sm font-semibold transition-all ${
                  isActive
                    ? 'bg-slate-900 text-white shadow-sm'
                    : 'border border-slate-200 bg-slate-50/70 text-slate-700 hover:border-slate-300 hover:bg-white'
                }`}
              >
                <span className="text-base leading-none">{cat.emoji}</span>
                <span>{cat.label}</span>
                <span
                  className={`rounded-full px-2 py-0.5 font-mono text-[11px] font-semibold ${
                    isActive
                      ? 'bg-white/20 text-white'
                      : 'bg-slate-200/80 text-slate-600'
                  }`}
                >
                  {count}
                </span>
              </button>
            );
          })}
        </div>

        {/* Dynamic Secondary Filter Bar */}
        {filterGroups.length > 0 ? (
          <div className="mt-3 flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-slate-200/80 bg-[#F8F7F4] px-4 py-3">
            <div className="flex flex-wrap items-center gap-x-6 gap-y-2.5">
              <div className="flex items-center gap-1.5 text-xs font-semibold uppercase tracking-wider text-slate-500">
                <SlidersHorizontal className="h-3.5 w-3.5 text-orange-600" />
                <span>Filters</span>
              </div>

              {filterGroups.map((group) => {
                const selectedVal = dynamicFilters[group.key] || '';
                return (
                  <div
                    key={group.key}
                    className="flex flex-wrap items-center gap-1.5"
                  >
                    <span className="mr-1 text-xs font-semibold text-slate-600">
                      {group.label}:
                    </span>
                    {group.options.map((option) => {
                      const active = selectedVal === option;
                      return (
                        <button
                          key={option}
                          type="button"
                          onClick={() =>
                            onChangeDynamicFilter(
                              group.key,
                              active ? '' : option
                            )
                          }
                          className={`rounded-lg px-2.5 py-1 text-xs font-medium transition ${
                            active
                              ? 'bg-orange-600 text-white shadow-xs'
                              : 'border border-slate-200 bg-white text-slate-700 hover:border-orange-300 hover:text-orange-700'
                          }`}
                        >
                          {option}
                        </button>
                      );
                    })}
                  </div>
                );
              })}
            </div>

            {hasActiveFilters && (
              <button
                type="button"
                onClick={onResetAllFilters}
                className="inline-flex items-center gap-1 text-xs font-semibold text-orange-700 hover:text-orange-800"
              >
                <RotateCcw className="h-3.5 w-3.5" />
                <span>Reset</span>
              </button>
            )}
          </div>
        ) : (
          <div className="mt-2.5 flex flex-wrap items-center justify-between gap-2 text-xs text-slate-500">
            <p>
              Select a category tab above to unlock gear-specific filters (Mount,
              Tent Capacity, Player Count, Gear Type).
            </p>
            {hasActiveFilters && (
              <button
                type="button"
                onClick={onResetAllFilters}
                className="inline-flex items-center gap-1 font-semibold text-orange-700 hover:text-orange-800"
              >
                <RotateCcw className="h-3.5 w-3.5" />
                <span>Clear active filters</span>
              </button>
            )}
          </div>
        )}
      </div>
    </section>
  );
}
