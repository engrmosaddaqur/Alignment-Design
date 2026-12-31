import React from 'react';

export type CadGlyph =
  | 'panel' | 'project' | 'import' | 'points' | 'edit' | 'groups' | 'tin' | 'spot'
  | 'halign' | 'track2' | 'staeq' | 'geom' | 'cant' | 'cantdiag' | 'find'
  | 'profile' | 'valign' | 'bands' | 'table' | 'info'
  | 'xsec' | 'sheet' | 'xsheet' | 'mass' | 'pdf' | 'layers' | 'struct'
  | 'xmlout' | 'xmlin' | 'kml' | 'demo' | 'rebuild' | 'valid' | 'help' | 'label' | 'menu';

interface CadIconProps {
  glyph: CadGlyph;
  size?: number;
  className?: string;
}

const INK = '#24292F';
const SLATE = '#64748B';
const GRID = '#94A3B8';
const FILL = '#EEF2F6';
const SHADE = '#CBD5E1';
const BLUE = '#0078D4';
const CYAN = '#0099DC';
const SKY = '#BAE6FD';
const GREEN = '#107C10';
const MINT = '#BBF7D0';
const RED = '#D13438';
const AMBER = '#C87D00';
const GOLD = '#FCD34D';

const Grip: React.FC<{ cx: number; cy: number; stroke: string; s?: number }> = ({
  cx, cy, stroke, s = 3,
}) => (
  <rect
    x={cx - s / 2}
    y={cy - s / 2}
    width={s}
    height={s}
    fill="#FFFFFF"
    stroke={stroke}
    strokeWidth={1.2}
  />
);

export const CadIcon: React.FC<CadIconProps> = ({ glyph, size = 16, className = '' }) => {
  const render = () => {
    switch (glyph) {
      case 'panel':
        return (
          <>
            <rect x="2.5" y="3" width="19" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <rect x="2.5" y="3" width="19" height="4.5" fill={BLUE} stroke={INK} strokeWidth="1.2" />
            <rect x="5" y="10" width="6" height="4" fill={SKY} stroke={BLUE} strokeWidth="1.1" />
            <rect x="13" y="10" width="6" height="4" fill={GOLD} stroke={AMBER} strokeWidth="1.1" />
            <rect x="5" y="16" width="14" height="2.8" fill={MINT} stroke={GREEN} strokeWidth="1.1" />
          </>
        );
      case 'project':
        return (
          <>
            <rect x="7" y="3" width="13" height="10" fill="#FFFFFF" stroke={SLATE} strokeWidth="1.2" />
            <line x1="9" y1="6" x2="17" y2="6" stroke={BLUE} strokeWidth="1.2" />
            <polygon points="2,6 9,6 11,8.5 22,8.5 22,20.5 2,20.5" fill={GOLD} stroke={AMBER} strokeWidth="1.4" strokeLinejoin="round" />
            <line x1="5" y1="12.5" x2="19" y2="12.5" stroke="#FFFFFF" strokeWidth="1.3" />
            <line x1="5" y1="16" x2="14" y2="16" stroke="#FFFFFF" strokeWidth="1.3" />
          </>
        );
      case 'import':
        return (
          <>
            <rect x="3.5" y="2.5" width="13" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.3" />
            <line x1="6" y1="7" x2="13" y2="7" stroke={SLATE} strokeWidth="1.2" />
            <line x1="6" y1="10.5" x2="11.5" y2="10.5" stroke={SLATE} strokeWidth="1.2" />
            <line x1="6" y1="14" x2="10" y2="14" stroke={SLATE} strokeWidth="1.2" />
            <circle cx="16.5" cy="15.5" r="5.2" fill="#FFFFFF" stroke={GREEN} strokeWidth="1.4" />
            <line x1="16.5" y1="12" x2="16.5" y2="17.5" stroke={GREEN} strokeWidth="1.7" />
            <polyline points="14,15.5 16.5,18.2 19,15.5" fill="none" stroke={GREEN} strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" />
          </>
        );
      case 'points':
        return (
          <>
            {[
              [6.5, 6.5, BLUE],
              [17.5, 7.5, RED],
              [12, 13, GREEN],
              [6.5, 18, RED],
              [17.5, 18, BLUE],
            ].map(([x, y, col], i) => (
              <g key={i}>
                <circle cx={x as number} cy={y as number} r="2.5" fill="#FFFFFF" stroke={col as string} strokeWidth="1.3" />
                <line x1={(x as number) - 1.3} y1={y as number} x2={(x as number) + 1.3} y2={y as number} stroke={col as string} strokeWidth="1" />
                <line x1={x as number} y1={(y as number) - 1.3} x2={x as number} y2={(y as number) + 1.3} stroke={col as string} strokeWidth="1" />
              </g>
            ))}
          </>
        );
      case 'edit':
        return (
          <>
            <Grip cx={6} cy={18} stroke={RED} s={5} />
            <polygon points="9.5,15 18.5,4 21.5,7 12.5,18 8,19.5" fill={GOLD} stroke={INK} strokeWidth="1.3" strokeLinejoin="round" />
            <line x1="16.5" y1="6" x2="19.5" y2="9" stroke={RED} strokeWidth="1.6" />
          </>
        );
      case 'groups':
        return (
          <>
            <rect x="2.5" y="4" width="12" height="12" fill={FILL} stroke={SLATE} strokeWidth="1.2" />
            <rect x="5.5" y="7" width="12" height="12" fill="#FFFFFF" stroke={INK} strokeWidth="1.3" />
            <circle cx="9" cy="11" r="1.4" fill={BLUE} />
            <circle cx="14" cy="15" r="1.4" fill={GREEN} />
            <polygon points="13,3.5 22,3.5 18.6,8.2 18.6,13 16.4,11.8 16.4,8.2" fill={SKY} stroke={BLUE} strokeWidth="1.2" strokeLinejoin="round" />
          </>
        );
      case 'tin':
        return (
          <>
            <polygon points="3,18.5 11.5,4 21,17 12,13" fill={MINT} />
            <polygon points="11.5,4 21,17 15,20.5 12,13" fill={SKY} />
            <polygon points="3,18.5 11.5,4 21,17 15,20.5" fill="none" stroke={GREEN} strokeWidth="1.5" strokeLinejoin="round" />
            <line x1="11.5" y1="4" x2="12" y2="13" stroke={GREEN} strokeWidth="1.2" />
            <line x1="3" y1="18.5" x2="12" y2="13" stroke={GREEN} strokeWidth="1.2" />
            <line x1="21" y1="17" x2="12" y2="13" stroke={GREEN} strokeWidth="1.2" />
            <line x1="15" y1="20.5" x2="12" y2="13" stroke={GREEN} strokeWidth="1.2" />
            {[[3, 18.5], [11.5, 4], [21, 17], [12, 13]].map(([x, y], i) => (
              <circle key={i} cx={x} cy={y} r="1.4" fill="#FFFFFF" stroke={INK} strokeWidth="1.1" />
            ))}
          </>
        );
      case 'spot':
        return (
          <>
            <line x1="3" y1="19.5" x2="21" y2="19.5" stroke={SLATE} strokeWidth="1.4" />
            <line x1="12" y1="11.5" x2="12" y2="19.5" stroke={INK} strokeWidth="1.4" />
            <circle cx="12" cy="8.5" r="5.2" fill="#FFFFFF" stroke={BLUE} strokeWidth="1.5" />
            <line x1="5.5" y1="8.5" x2="18.5" y2="8.5" stroke={BLUE} strokeWidth="1.1" />
            <line x1="12" y1="2.5" x2="12" y2="14.5" stroke={BLUE} strokeWidth="1.1" />
            <circle cx="12" cy="8.5" r="1.6" fill={RED} />
          </>
        );
      case 'halign':
        return (
          <>
            <polyline points="2.5,19.5 9,8 21.5,8" fill="none" stroke={SLATE} strokeWidth="1.2" strokeDasharray="2 1.5" />
            <path d="M 2.5 19.5 L 6.5 12.6 Q 9 8 14.5 8 L 21.5 8" fill="none" stroke={BLUE} strokeWidth="2.2" strokeLinecap="round" />
            <polygon points="9,4.2 12,9.5 6,9.5" fill={RED} stroke={INK} strokeWidth="1" strokeLinejoin="round" />
            <Grip cx={2.5} cy={19.5} stroke={BLUE} s={3.2} />
            <Grip cx={21.5} cy={8} stroke={BLUE} s={3.2} />
          </>
        );
      case 'track2':
        return (
          <>
            {[5.5, 9.8, 14.2, 18.5].map((y) => (
              <line key={y} x1="2.5" y1={y} x2="21.5" y2={y} stroke={AMBER} strokeWidth="2" />
            ))}
            <line x1="5.5" y1="3" x2="4" y2="21" stroke={INK} strokeWidth="1.8" />
            <line x1="9.5" y1="3" x2="8" y2="21" stroke={INK} strokeWidth="1.8" />
            <line x1="16" y1="3" x2="14.5" y2="21" stroke={BLUE} strokeWidth="1.8" />
            <line x1="20" y1="3" x2="18.5" y2="21" stroke={BLUE} strokeWidth="1.8" />
          </>
        );
      case 'staeq':
        return (
          <>
            <line x1="2.5" y1="12" x2="21.5" y2="12" stroke={INK} strokeWidth="1.5" />
            <line x1="12" y1="3.5" x2="12" y2="20.5" stroke={RED} strokeWidth="1.8" />
            <rect x="6.5" y="7" width="11" height="10" fill="#FFFFFF" stroke={BLUE} strokeWidth="1.3" />
            <line x1="9" y1="10.6" x2="15" y2="10.6" stroke={BLUE} strokeWidth="1.6" />
            <line x1="9" y1="13.6" x2="15" y2="13.6" stroke={BLUE} strokeWidth="1.6" />
          </>
        );
      case 'geom':
        return (
          <>
            <polyline points="3,18 9.5,7 16.5,15 21,5.5" fill="none" stroke={INK} strokeWidth="1.8" strokeLinejoin="round" />
            <Grip cx={3} cy={18} stroke={BLUE} s={3.6} />
            <Grip cx={9.5} cy={7} stroke={RED} s={4} />
            <Grip cx={16.5} cy={15} stroke={BLUE} s={3.6} />
            <Grip cx={21} cy={5.5} stroke={BLUE} s={3.6} />
          </>
        );
      case 'cant':
        return (
          <>
            <line x1="2.5" y1="19" x2="21.5" y2="19" stroke={SLATE} strokeWidth="1.4" />
            <polygon points="3.5,16.5 20.5,11 21,13.6 4,19" fill={GOLD} stroke={INK} strokeWidth="1.2" strokeLinejoin="round" />
            <rect x="5.5" y="12.2" width="2.8" height="3.5" fill={INK} />
            <rect x="16.5" y="7.2" width="2.8" height="3.5" fill={RED} stroke={INK} strokeWidth="0.6" />
            <line x1="21" y1="11.5" x2="21" y2="18.8" stroke={BLUE} strokeWidth="1.5" />
          </>
        );
      case 'cantdiag':
        return (
          <>
            <line x1="2.5" y1="18.5" x2="21.5" y2="18.5" stroke={INK} strokeWidth="1.4" />
            <polygon points="3.5,18.5 8,7.5 16,7.5 20.5,18.5" fill={SKY} stroke={BLUE} strokeWidth="1.7" strokeLinejoin="round" />
            <line x1="8" y1="7.5" x2="8" y2="18.5" stroke={SLATE} strokeWidth="1" strokeDasharray="2 1.5" />
            <line x1="16" y1="7.5" x2="16" y2="18.5" stroke={SLATE} strokeWidth="1" strokeDasharray="2 1.5" />
            <circle cx="8" cy="7.5" r="1.5" fill={RED} stroke={INK} strokeWidth="0.8" />
            <circle cx="16" cy="7.5" r="1.5" fill={RED} stroke={INK} strokeWidth="0.8" />
          </>
        );
      case 'find':
        return (
          <>
            <line x1="2.5" y1="11" x2="15" y2="11" stroke={SLATE} strokeWidth="1.2" strokeDasharray="2 1.5" />
            <circle cx="10.5" cy="10.5" r="6.2" fill="#FFFFFF" stroke={INK} strokeWidth="1.7" />
            <line x1="7.5" y1="10.5" x2="13.5" y2="10.5" stroke={BLUE} strokeWidth="1.4" />
            <line x1="10.5" y1="7.5" x2="10.5" y2="13.5" stroke={BLUE} strokeWidth="1.4" />
            <line x1="15.2" y1="15.2" x2="21" y2="21" stroke={BLUE} strokeWidth="2.8" strokeLinecap="round" />
          </>
        );
      case 'profile':
        return (
          <>
            <rect x="2.5" y="3" width="19" height="17" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <line x1="7.5" y1="3" x2="7.5" y2="20" stroke={GRID} strokeWidth="0.9" />
            <line x1="12.5" y1="3" x2="12.5" y2="20" stroke={GRID} strokeWidth="0.9" />
            <line x1="17.5" y1="3" x2="17.5" y2="20" stroke={GRID} strokeWidth="0.9" />
            <line x1="2.5" y1="8" x2="21.5" y2="8" stroke={GRID} strokeWidth="0.9" />
            <line x1="2.5" y1="13.5" x2="21.5" y2="13.5" stroke={GRID} strokeWidth="0.9" />
            <polyline points="2.5,15.5 7,10 11.5,13 16,7.5 21.5,11" fill="none" stroke={GREEN} strokeWidth="2" strokeLinejoin="round" />
            <line x1="2.5" y1="20" x2="21.5" y2="20" stroke={BLUE} strokeWidth="1.6" />
          </>
        );
      case 'valign':
        return (
          <>
            <rect x="2.5" y="3" width="19" height="17" fill="#FFFFFF" stroke={GRID} strokeWidth="1.1" />
            <polyline points="2.5,18.5 12,5.5 21.5,17" fill="none" stroke={SLATE} strokeWidth="1.2" strokeDasharray="2 1.5" />
            <path d="M 2.5 18.5 Q 12 2.5 21.5 17" fill="none" stroke={BLUE} strokeWidth="2.1" strokeLinecap="round" />
            <polygon points="12,3.2 15,8 9,8" fill={RED} stroke={INK} strokeWidth="1" strokeLinejoin="round" />
          </>
        );
      case 'bands':
        return (
          <>
            <rect x="2.5" y="3" width="19" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <rect x="2.5" y="3" width="19" height="5.5" fill={SKY} stroke={INK} strokeWidth="1.1" />
            <rect x="2.5" y="9" width="19" height="5.5" fill={MINT} stroke={INK} strokeWidth="1.1" />
            <rect x="2.5" y="15" width="19" height="6" fill={GOLD} stroke={INK} strokeWidth="1.1" />
            <line x1="8" y1="3" x2="8" y2="21" stroke={INK} strokeWidth="1.2" />
          </>
        );
      case 'table':
        return (
          <>
            <rect x="2.5" y="3.5" width="18.5" height="16" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <rect x="2.5" y="3.5" width="18.5" height="4.5" fill={GREEN} stroke={INK} strokeWidth="1.1" />
            <line x1="2.5" y1="12" x2="21" y2="12" stroke={GRID} strokeWidth="1.1" />
            <line x1="2.5" y1="16" x2="21" y2="16" stroke={GRID} strokeWidth="1.1" />
            <line x1="8.5" y1="8" x2="8.5" y2="19.5" stroke={GRID} strokeWidth="1.1" />
            <line x1="14.5" y1="8" x2="14.5" y2="19.5" stroke={GRID} strokeWidth="1.1" />
            <line x1="2.5" y1="8" x2="21" y2="8" stroke={INK} strokeWidth="1.2" />
          </>
        );
      case 'info':
        return (
          <>
            <line x1="2" y1="12" x2="14" y2="12" stroke={INK} strokeWidth="1.4" />
            <line x1="8" y1="6" x2="8" y2="18" stroke={INK} strokeWidth="1.4" />
            <Grip cx={8} cy={12} stroke={RED} s={3.8} />
            <circle cx="16.5" cy="15" r="5.8" fill={BLUE} stroke={INK} strokeWidth="1.1" />
            <circle cx="16.5" cy="12" r="1.1" fill="#FFFFFF" />
            <line x1="16.5" y1="14.4" x2="16.5" y2="18.3" stroke="#FFFFFF" strokeWidth="2" strokeLinecap="round" />
          </>
        );
      case 'xsec':
        return (
          <>
            <rect x="2" y="3" width="20" height="18" fill="#FFFFFF" stroke={GRID} strokeWidth="1.1" />
            <polygon points="3.5,17 8.5,9 15.5,9 20.5,17" fill={GOLD} stroke={INK} strokeWidth="1.7" strokeLinejoin="round" />
            <line x1="2" y1="17" x2="22" y2="17" stroke={GREEN} strokeWidth="1.6" />
            <line x1="12" y1="4.5" x2="12" y2="19.5" stroke={RED} strokeWidth="1.1" strokeDasharray="2 1.5" />
            <rect x="9.5" y="7.6" width="5" height="1.5" fill={BLUE} stroke={INK} strokeWidth="0.7" />
          </>
        );
      case 'sheet':
        return (
          <>
            <rect x="2.5" y="3" width="19" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.5" />
            <rect x="4.2" y="4.8" width="15.6" height="6.8" fill={SKY} stroke={BLUE} strokeWidth="1" />
            <rect x="4.2" y="12.8" width="10.2" height="6.4" fill={MINT} stroke={GREEN} strokeWidth="1" />
            <rect x="15.4" y="14.8" width="4.4" height="4.4" fill={FILL} stroke={INK} strokeWidth="1.1" />
            <line x1="15.4" y1="17" x2="19.8" y2="17" stroke={SLATE} strokeWidth="0.9" />
          </>
        );
      case 'xsheet':
        return (
          <>
            <rect x="2.5" y="3" width="19" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.5" />
            {[
              [4.2, 4.8],
              [13, 4.8],
              [4.2, 12.8],
              [13, 12.8],
            ].map(([x, y], i) => (
              <g key={i}>
                <rect x={x} y={y} width="7" height="6.2" fill={FILL} stroke={BLUE} strokeWidth="1.1" />
                <polyline
                  points={`${x + 0.8},${y + 4.8} ${x + 2.4},${y + 2.3} ${x + 4.6},${y + 2.3} ${x + 6.2},${y + 4.8}`}
                  fill="none"
                  stroke={INK}
                  strokeWidth="1"
                />
              </g>
            ))}
          </>
        );
      case 'mass':
        return (
          <>
            <polygon points="3,12.5 7.5,5 12,12.5" fill={MINT} />
            <polygon points="12,12.5 16.5,19.5 21,12.5" fill={GOLD} />
            <line x1="2.5" y1="12.5" x2="21.5" y2="12.5" stroke={INK} strokeWidth="1.4" />
            <polyline points="3,12.5 7.5,5 12,12.5 16.5,19.5 21,12.5" fill="none" stroke={BLUE} strokeWidth="1.9" strokeLinejoin="round" />
          </>
        );
      case 'pdf':
        return (
          <>
            <rect x="5.5" y="3" width="13" height="6" fill="#FFFFFF" stroke={INK} strokeWidth="1.3" />
            <rect x="2.5" y="8.5" width="19" height="8.5" fill={FILL} stroke={INK} strokeWidth="1.5" />
            <rect x="6" y="13.5" width="12" height="8" fill="#FFFFFF" stroke={INK} strokeWidth="1.3" />
            <rect x="6" y="16" width="12" height="3.6" fill={RED} />
            <circle cx="18.5" cy="11.2" r="1.2" fill={GREEN} />
          </>
        );
      case 'layers':
        return (
          <>
            <polygon points="12,11.5 21,15.7 12,19.9 3,15.7" fill={MINT} stroke={GREEN} strokeWidth="1.3" strokeLinejoin="round" />
            <polygon points="12,7.3 21,11.5 12,15.7 3,11.5" fill={SKY} stroke={BLUE} strokeWidth="1.3" strokeLinejoin="round" />
            <polygon points="12,3 21,7.2 12,11.4 3,7.2" fill={GOLD} stroke={AMBER} strokeWidth="1.3" strokeLinejoin="round" />
          </>
        );
      case 'struct':
        return (
          <>
            <line x1="2.5" y1="19.5" x2="21.5" y2="19.5" stroke={CYAN} strokeWidth="1.8" />
            <rect x="4.5" y="11.5" width="2.5" height="8" fill={SHADE} stroke={INK} strokeWidth="1.2" />
            <rect x="17" y="11.5" width="2.5" height="8" fill={SHADE} stroke={INK} strokeWidth="1.2" />
            <line x1="2.5" y1="11.5" x2="21.5" y2="11.5" stroke={INK} strokeWidth="2" />
            <polyline points="4.5,11.5 8.5,5.5 15.5,5.5 19.5,11.5" fill="none" stroke={RED} strokeWidth="1.6" strokeLinejoin="round" />
            <line x1="8.5" y1="5.5" x2="12" y2="11.5" stroke={RED} strokeWidth="1.2" />
            <line x1="15.5" y1="5.5" x2="12" y2="11.5" stroke={RED} strokeWidth="1.2" />
          </>
        );
      case 'xmlout':
        return (
          <>
            <rect x="3" y="3" width="13" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <polyline points="9.5,9 6,12 9.5,15" fill="none" stroke={SLATE} strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" />
            <line x1="12.5" y1="12" x2="21" y2="12" stroke={BLUE} strokeWidth="2.1" strokeLinecap="round" />
            <polyline points="17.5,8.2 21.3,12 17.5,15.8" fill="none" stroke={BLUE} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
          </>
        );
      case 'xmlin':
        return (
          <>
            <rect x="8" y="3" width="13" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <polyline points="14.5,9 18,12 14.5,15" fill="none" stroke={SLATE} strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" />
            <line x1="2.5" y1="12" x2="11.2" y2="12" stroke={GREEN} strokeWidth="2.1" strokeLinecap="round" />
            <polyline points="8,8.2 11.8,12 8,15.8" fill="none" stroke={GREEN} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
          </>
        );
      case 'kml':
        return (
          <>
            <circle cx="10.5" cy="12.5" r="8" fill={SKY} stroke={BLUE} strokeWidth="1.5" />
            <ellipse cx="10.5" cy="12.5" rx="3.8" ry="8" fill="none" stroke={BLUE} strokeWidth="1.1" />
            <line x1="2.5" y1="12.5" x2="18.5" y2="12.5" stroke={BLUE} strokeWidth="1.1" />
            <polygon points="17.5,14.5 14,8 21,8" fill={RED} />
            <circle cx="17.5" cy="7" r="3.8" fill={RED} stroke={INK} strokeWidth="1" />
            <circle cx="17.5" cy="7" r="1.4" fill="#FFFFFF" />
          </>
        );
      case 'demo':
        return (
          <>
            <rect x="2.5" y="3.5" width="19" height="17" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <rect x="2.5" y="3.5" width="19" height="4" fill={FILL} stroke={INK} strokeWidth="1.1" />
            <polygon points="9.5,9.5 17.5,13.8 9.5,18" fill={GREEN} stroke={INK} strokeWidth="1.1" strokeLinejoin="round" />
          </>
        );
      case 'rebuild':
        return (
          <>
            <path d="M 5.8 8.2 A 7.2 7.2 0 0 1 18.8 10.5" fill="none" stroke={BLUE} strokeWidth="2.1" strokeLinecap="round" />
            <polyline points="15.8,9.6 18.8,12.8 21.2,8.8" fill="none" stroke={BLUE} strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
            <path d="M 18.2 15.8 A 7.2 7.2 0 0 1 5.2 13.5" fill="none" stroke={GREEN} strokeWidth="2.1" strokeLinecap="round" />
            <polyline points="8.2,14.4 5.2,11.2 2.8,15.2" fill="none" stroke={GREEN} strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
          </>
        );
      case 'valid':
        return (
          <>
            <rect x="3" y="3" width="14" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <line x1="6" y1="7.5" x2="14" y2="7.5" stroke={SLATE} strokeWidth="1.2" />
            <line x1="6" y1="11.5" x2="11.5" y2="11.5" stroke={SLATE} strokeWidth="1.2" />
            <circle cx="16.5" cy="15.5" r="5.5" fill={GREEN} stroke={INK} strokeWidth="1.1" />
            <polyline points="13.8,15.6 15.8,17.8 19.4,13.4" fill="none" stroke="#FFFFFF" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
          </>
        );
      case 'help':
        return (
          <>
            <circle cx="12" cy="12" r="9.2" fill={BLUE} stroke={INK} strokeWidth="1.2" />
            <path d="M 9.3 8.8 C 9.3 6.5 14.7 6.5 14.7 9 C 14.7 11 12 11.4 12 13.8" fill="none" stroke="#FFFFFF" strokeWidth="2.1" strokeLinecap="round" />
            <circle cx="12" cy="16.9" r="1.25" fill="#FFFFFF" />
          </>
        );
      case 'label':
        return (
          <>
            <line x1="3.5" y1="19.5" x2="9.5" y2="12.5" stroke={INK} strokeWidth="1.5" strokeLinecap="round" />
            <circle cx="3.5" cy="19.5" r="2" fill={RED} stroke={INK} strokeWidth="1" />
            <rect x="8.5" y="3.5" width="13" height="10" fill="#FFFFFF" stroke={BLUE} strokeWidth="1.4" />
            <line x1="10.8" y1="6.8" x2="19.2" y2="6.8" stroke={INK} strokeWidth="1.4" />
            <line x1="10.8" y1="10.2" x2="16.8" y2="10.2" stroke={GREEN} strokeWidth="1.4" />
          </>
        );
      case 'menu':
        return (
          <>
            <rect x="2.5" y="3" width="19" height="18" fill="#FFFFFF" stroke={INK} strokeWidth="1.4" />
            <rect x="2.5" y="3" width="19" height="4.5" fill={BLUE} stroke={INK} strokeWidth="1.2" />
            <line x1="5.5" y1="11" x2="18.5" y2="11" stroke={INK} strokeWidth="1.7" />
            <line x1="5.5" y1="14.5" x2="18.5" y2="14.5" stroke={CYAN} strokeWidth="1.7" />
            <line x1="5.5" y1="18" x2="14.5" y2="18" stroke={INK} strokeWidth="1.7" />
          </>
        );
    }
  };

  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      className={`shrink-0 ${className}`}
      aria-hidden="true"
    >
      {render()}
    </svg>
  );
};
