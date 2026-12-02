/// Center of cell [index] of [count] equal cells spanning `x ∈ [-1, 1]`.
double gridCellCenterX(int index, int count) => -1 + (index + 0.5) * 2 / count;
