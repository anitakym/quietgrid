import { describe, expect, it, Level, Size, TestType } from '@ohos/hypium';
import { SudokuDifficulty, SudokuEngine, SudokuPuzzle } from '../../../main/ets/model/SudokuEngine';

export default function sudokuEngineTest(): void {
  describe('SudokuEngineTest', () => {
    it('shouldCreatePlayablePuzzle', TestType.FUNCTION | Size.SMALLTEST | Level.LEVEL1, () => {
      const result: SudokuPuzzle = SudokuEngine.createPuzzle(SudokuDifficulty.EASY);
      expect(result.puzzle.length).assertEqual(81);
      expect(result.solution.length).assertEqual(81);
      expect(result.puzzle.filter((value: number) => value === 0).length).assertEqual(36);
      expect(SudokuEngine.isComplete(result.solution, result.solution)).assertTrue();
    });

    it('shouldValidateEntries', TestType.FUNCTION | Size.SMALLTEST | Level.LEVEL1, () => {
      const result: SudokuPuzzle = SudokuEngine.createPuzzle(SudokuDifficulty.MEDIUM);
      const emptyIndex: number = result.puzzle.findIndex((value: number) => value === 0);
      expect(emptyIndex >= 0).assertTrue();
      expect(SudokuEngine.isCorrect(result.solution, emptyIndex, result.solution[emptyIndex])).assertTrue();
      expect(SudokuEngine.isComplete(result.puzzle, result.solution)).assertFalse();
    });
  });
}