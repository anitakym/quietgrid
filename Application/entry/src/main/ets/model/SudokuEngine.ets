export enum SudokuDifficulty {
  EASY,
  MEDIUM,
  HARD
}

export class SudokuPuzzle {
  puzzle: Array<number>;
  solution: Array<number>;

  constructor(puzzle: Array<number>, solution: Array<number>) {
    this.puzzle = puzzle;
    this.solution = solution;
  }
}

export class SudokuEngine {
  static createPuzzle(difficulty: SudokuDifficulty): SudokuPuzzle {
    const emptyCells: number = SudokuEngine.emptyCellCount(difficulty);
    let bestPuzzle: Array<number> = [];
    let bestSolution: Array<number> = [];
    let bestEmptyCount: number = 0;

    for (let attempt: number = 0; attempt < 5; attempt++) {
      const solution: Array<number> = SudokuEngine.createSolution();
      const puzzle: Array<number> = solution.slice();
      const positions: Array<number> = SudokuEngine.shuffledRange(81);
      let removed: number = 0;

      for (const position of positions) {
        if (removed >= emptyCells) {
          break;
        }
        const value: number = puzzle[position];
        puzzle[position] = 0;
        const candidate: Array<number> = puzzle.slice();
        if (SudokuEngine.countSolutions(candidate, 2) === 1) {
          removed++;
        } else {
          puzzle[position] = value;
        }
      }

      if (removed > bestEmptyCount) {
        bestEmptyCount = removed;
        bestPuzzle = puzzle;
        bestSolution = solution;
      }
      if (removed === emptyCells) {
        return new SudokuPuzzle(puzzle, solution);
      }
    }

    return new SudokuPuzzle(bestPuzzle, bestSolution);
  }

  static isCorrect(solution: Array<number>, index: number, value: number): boolean {
    return index >= 0 && index < solution.length && value === solution[index];
  }

  static isComplete(board: Array<number>, solution: Array<number>): boolean {
    if (board.length !== 81 || solution.length !== 81) {
      return false;
    }
    for (let index: number = 0; index < 81; index++) {
      if (board[index] !== solution[index]) {
        return false;
      }
    }
    return true;
  }

  private static emptyCellCount(difficulty: SudokuDifficulty): number {
    if (difficulty === SudokuDifficulty.EASY) {
      return 36;
    }
    if (difficulty === SudokuDifficulty.MEDIUM) {
      return 46;
    }
    return 52;
  }

  private static createSolution(): Array<number> {
    const digits: Array<number> = SudokuEngine.shuffledRange(9).map((value: number) => value + 1);
    const rows: Array<number> = SudokuEngine.shuffledGroups();
    const columns: Array<number> = SudokuEngine.shuffledGroups();
    const solution: Array<number> = [];

    for (const row of rows) {
      for (const column of columns) {
        const patternIndex: number = (row * 3 + Math.floor(row / 3) + column) % 9;
        solution.push(digits[patternIndex]);
      }
    }
    return solution;
  }

  private static shuffledGroups(): Array<number> {
    const result: Array<number> = [];
    const groups: Array<number> = SudokuEngine.shuffledRange(3);
    for (const group of groups) {
      const inner: Array<number> = SudokuEngine.shuffledRange(3);
      for (const offset of inner) {
        result.push(group * 3 + offset);
      }
    }
    return result;
  }

  private static shuffledRange(length: number): Array<number> {
    const values: Array<number> = [];
    for (let index: number = 0; index < length; index++) {
      values.push(index);
    }
    for (let index: number = values.length - 1; index > 0; index--) {
      const target: number = Math.floor(Math.random() * (index + 1));
      const value: number = values[index];
      values[index] = values[target];
      values[target] = value;
    }
    return values;
  }

  private static countSolutions(board: Array<number>, limit: number): number {
    let emptyIndex: number = -1;
    let fewestCandidates: number = 10;

    for (let index: number = 0; index < board.length; index++) {
      if (board[index] !== 0) {
        continue;
      }
      const candidateCount: number = SudokuEngine.candidateCount(board, index);
      if (candidateCount < fewestCandidates) {
        fewestCandidates = candidateCount;
        emptyIndex = index;
        if (candidateCount <= 1) {
          break;
        }
      }
    }

    if (emptyIndex === -1) {
      return 1;
    }
    if (fewestCandidates === 0) {
      return 0;
    }

    let solutions: number = 0;
    for (let value: number = 1; value <= 9; value++) {
      if (!SudokuEngine.canPlace(board, emptyIndex, value)) {
        continue;
      }
      board[emptyIndex] = value;
      solutions += SudokuEngine.countSolutions(board, limit - solutions);
      board[emptyIndex] = 0;
      if (solutions >= limit) {
        return solutions;
      }
    }
    return solutions;
  }

  private static candidateCount(board: Array<number>, index: number): number {
    let count: number = 0;
    for (let value: number = 1; value <= 9; value++) {
      if (SudokuEngine.canPlace(board, index, value)) {
        count++;
      }
    }
    return count;
  }

  private static canPlace(board: Array<number>, index: number, value: number): boolean {
    const row: number = Math.floor(index / 9);
    const column: number = index % 9;
    for (let offset: number = 0; offset < 9; offset++) {
      if (board[row * 9 + offset] === value || board[offset * 9 + column] === value) {
        return false;
      }
    }

    const boxRow: number = Math.floor(row / 3) * 3;
    const boxColumn: number = Math.floor(column / 3) * 3;
    for (let rowOffset: number = 0; rowOffset < 3; rowOffset++) {
      for (let columnOffset: number = 0; columnOffset < 3; columnOffset++) {
        if (board[(boxRow + rowOffset) * 9 + boxColumn + columnOffset] === value) {
          return false;
        }
      }
    }
    return true;
  }
}