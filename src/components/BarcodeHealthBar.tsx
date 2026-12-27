import React from 'react';

const WIDTHS = [3, 6, 2, 5, 3, 8, 2, 4, 6, 3, 2, 7, 4, 2, 5, 3, 6, 2, 8, 3, 4, 2, 6, 3, 5, 2, 7, 3, 4, 6, 2, 5, 3, 6];
const SPAN = WIDTHS.reduce((acc, w) => acc + w + 2, 0);

const ENDS: number[] = [];
{
  let at = 0;
  for (const w of WIDTHS) {
    at += w + 2;
    ENDS.push((at - (w + 2) * 0.5) / SPAN);
  }
}

function litCount(share: number): number {
  if (share <= 0) return 0;
  let n = 1;
  for (let i = 1; i < ENDS.length; i++) {
    if (ENDS[i] <= share) n = i + 1;
  }
  return n;
}

interface BarcodeHealthBarProps {
  side: 'left' | 'right';
  share: number; // 0..1
  scarPct?: number; // 0..100 for player carried wounds
  isBoss?: boolean;
  label?: string;
}

export const BarcodeHealthBar: React.FC<BarcodeHealthBarProps> = ({
  side,
  share,
  scarPct = 100,
  isBoss = false,
  label,
}) => {
  const clamped = Math.max(0, Math.min(1, share));
  const pct = clamped <= 0 ? 0 : Math.max(1, Math.min(100, Math.round(clamped * 100)));
  const count = litCount(clamped);
  const scarLimit = side === 'left' && scarPct < 100 ? litCount(scarPct / 100) : WIDTHS.length;

  const baseColor = side === 'left' ? (clamped < 0.3 ? '#FF4A55' : '#F4F7F7') : isBoss ? '#E9B24A' : '#E8323D';

  const stripes = side === 'left' ? [...WIDTHS].reverse() : WIDTHS;

  return (
    <div className="flex flex-col gap-1 w-full">
      {label && (
        <div
          className={`text-[11px] uppercase tracking-[0.16em] font-semibold flex items-center gap-2 ${
            side === 'left' ? 'justify-start text-[#A9B8B6]' : 'justify-end text-[#A9B8B6]'
          }`}
        >
          <span>{label}</span>
          {side === 'left' && scarPct < 100 && (
            <span className="text-[10px] text-[#FF4A55] font-mono-tech">SCAR {100 - scarPct}%</span>
          )}
        </div>
      )}
      <div
        className="relative h-8 w-full flex items-center px-3 overflow-hidden"
        style={{
          backgroundImage: `url('/textures/${side === 'left' ? 'fl_hp_left.png' : 'fl_hp_right.png'}')`,
          backgroundSize: '100% 100%',
          backgroundColor: 'rgba(4,7,8,0.88)',
          border: '1px solid rgba(255,255,255,0.12)',
        }}
      >
        {side === 'left' && (
          <span
            className="font-mono-tech text-xs font-bold w-9 shrink-0 transition-colors"
            style={{ color: baseColor }}
          >
            {pct}
          </span>
        )}
        <div
          className={`flex-1 flex items-center gap-[2px] h-[15px] ${
            side === 'left' ? 'justify-end' : 'justify-start'
          }`}
        >
          {stripes.map((w, idx) => {
            const logicalIdx = side === 'left' ? WIDTHS.length - idx : idx + 1;
            const isLit = logicalIdx <= count;
            const isScar = !isLit && logicalIdx > scarLimit;
            return (
              <span
                key={idx}
                className="h-full transition-all duration-200 rounded-[0.5px]"
                style={{
                  width: `${w}px`,
                  flexGrow: 1,
                  maxWidth: `${w * 1.4}px`,
                  backgroundColor: isLit ? baseColor : isScar ? '#8E1F28' : baseColor,
                  opacity: isLit ? 1 : isScar ? 0.6 : 0.13,
                  boxShadow: isLit ? `0 0 6px ${baseColor}55` : 'none',
                }}
              />
            );
          })}
        </div>
        {side === 'right' && (
          <span
            className="font-mono-tech text-xs font-bold w-9 text-right shrink-0 transition-colors"
            style={{ color: baseColor }}
          >
            {pct}
          </span>
        )}
      </div>
    </div>
  );
};
