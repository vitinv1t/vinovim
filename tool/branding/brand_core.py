"""Shared VINOVIM geometry and palette (120 x 120 design grid)."""
from __future__ import annotations

# ONDA: two rising lobes · NEXO: they merge into one body · PORTAL: the opening
BODY = ('M58 100 C 44 100 22 82 18 60 C 15 44 20 30 32 28 C 44 26 50 38 55 48 '
        'C 58 40 66 18 82 14 C 98 10 106 24 104 42 C 102 66 80 100 58 100 Z')
PCX, PCY, PR = 80.0, 36.0, 8.5
PORTAL = (f'M{PCX + PR} {PCY} A{PR} {PR} 0 1 0 {PCX - PR} {PCY} '
          f'A{PR} {PR} 0 1 0 {PCX + PR} {PCY} Z')
SYMBOL = BODY + ' ' + PORTAL
CENTER = (60.0, 57.0)

PINK, MAGENTA, VIOLET, BLUE = '#FF86C8', '#E53FD3', '#8B4DFF', '#4C7BFF'
CYAN, INK, VOID, CANVAS, WHITE = '#8FE3FF', '#120818', '#050409', '#0A0810', '#FFFFFF'
MOUTH, TONGUE, BLUSH_C = '#3A0A1E', '#FF4F7B', '#FF7FB8'
