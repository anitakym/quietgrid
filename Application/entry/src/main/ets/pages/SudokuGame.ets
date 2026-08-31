import { promptAction, router } from '@kit.ArkUI';
import { SudokuDifficulty, SudokuEngine, SudokuPuzzle } from '../model/SudokuEngine';

interface SudokuRouteParams {
  difficulty?: SudokuDifficulty;
}

@Entry
@Component
struct SudokuGame {
  private readonly cellIndexes: Array<number> = [
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17,
    18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35,
    36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53,
    54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71,
    72, 73, 74, 75, 76, 77, 78, 79, 80
  ];
  private readonly numberOptions: Array<number> = [1, 2, 3, 4, 5, 6, 7, 8, 9];
  private timerId: number = -1;
  private puzzle: Array<number> = [];
  private solution: Array<number> = [];
  @State private difficulty: SudokuDifficulty = SudokuDifficulty.EASY;
  @State private board: Array<number> = [];
  @State private cellStates: Array<number> = [];
  @State private selectedIndex: number = -1;
  @State private elapsedSeconds: number = 0;
  @State private feedbackText: string = '选择一个空格，再填写数字';
  @State private feedbackState: number = 0;
  @State private completed: boolean = false;
  @State private celebrationScale: number = 0.82;
  @State private celebrationOpacity: number = 0;

  aboutToAppear(): void {
    const params: SudokuRouteParams = router.getParams() as SudokuRouteParams;
    this.difficulty = params.difficulty === SudokuDifficulty.MEDIUM ||
      params.difficulty === SudokuDifficulty.HARD ? params.difficulty : SudokuDifficulty.EASY;
    const generated: SudokuPuzzle = SudokuEngine.createPuzzle(this.difficulty);
    this.puzzle = generated.puzzle;
    this.solution = generated.solution;
    this.board = generated.puzzle.slice();
    this.cellStates = new Array<number>(81).fill(0);
    this.startTimer();
  }

  aboutToDisappear(): void {
    this.stopTimer();
    this.puzzle = [];
    this.solution = [];
    this.board = [];
    this.cellStates = [];
  }

  onBackPress(): boolean {
    this.requestExit();
    return true;
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Button('退出')
            .height(40)
            .fontSize(14)
            .fontColor('#242424')
            .backgroundColor('#ECECE9')
            .borderRadius(6)
            .onClick(() => {
              this.requestExit();
            })

          Blank()

          Column() {
            Text(this.difficultyLabel())
              .fontSize(12)
              .fontColor('#777771')
            Text(this.formatTime())
              .fontSize(21)
              .fontWeight(FontWeight.Bold)
              .fontColor('#202020')
              .fontFamily('monospace')
          }
          .alignItems(HorizontalAlign.End)
        }
        .width('100%')

        Column() {
          Grid() {
            ForEach(this.cellIndexes, (index: number) => {
              GridItem() {
                Text(this.board[index] === 0 ? '' : `${this.board[index]}`)
                  .width('100%')
                  .height('100%')
                  .textAlign(TextAlign.Center)
                  .fontSize(23)
                  .fontWeight(this.puzzle[index] !== 0 ? FontWeight.Bold : FontWeight.Medium)
                  .fontColor(this.cellFontColor(index))
                  .backgroundColor(this.cellBackgroundColor(index))
              }
              .border({ width: this.cellBorderWidth(index), color: '#323230' })
              .onClick(() => {
                this.selectCell(index);
              })
            }, (index: number) => `${index}`)
          }
          .columnsTemplate('repeat(9, 1fr)')
          .rowsTemplate('repeat(9, 1fr)')
          .width('100%')
          .aspectRatio(1)
          .backgroundColor('#323230')
          .border({ width: 2, color: '#202020' })
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .margin({ top: 28 })

        Row() {
          Text(this.feedbackText)
            .fontSize(14)
            .fontColor(this.feedbackColor())
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .height(44)
        .justifyContent(FlexAlign.Center)

        Grid() {
          ForEach(this.numberOptions, (value: number) => {
            GridItem() {
              Text(`${value}`)
                .width('100%')
                .height('100%')
                .textAlign(TextAlign.Center)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#202020')
                .backgroundColor('#ECECE7')
                .borderRadius(6)
            }
            .onClick(() => {
              if (!this.completed) {
                this.enterNumber(value);
              }
            })
          }, (value: number) => `${value}`)
        }
        .columnsTemplate('repeat(9, 1fr)')
        .columnsGap(6)
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .height(48)

        Button('清除当前填写')
          .height(42)
          .margin({ top: 14 })
          .fontSize(14)
          .fontColor('#5B5B56')
          .backgroundColor(Color.Transparent)
          .enabled(this.canClearSelectedCell())
          .onClick(() => {
            this.clearSelectedCell();
          })

        Blank()
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Center)
      .padding({ left: 18, right: 18, top: 20, bottom: 16 })
      .backgroundColor('#F8F8F5')

      if (this.completed) {
        Column() {
          Stack() {
            Circle()
              .width(104)
              .height(104)
              .fill('#DDE9DF')
            Text('完成')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#274532')
          }

          Text('数独完成')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor('#181818')
            .margin({ top: 22 })
          Text(`用时 ${this.formatTime()}`)
            .fontSize(15)
            .fontColor('#6A6A65')
            .margin({ top: 8, bottom: 26 })

          Button('返回开始页')
            .width(220)
            .height(50)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .backgroundColor('#181818')
            .borderRadius(6)
            .onClick(() => {
              router.back();
            })
        }
        .width('86%')
        .constraintSize({ maxWidth: 380 })
        .padding({ top: 36, bottom: 32, left: 24, right: 24 })
        .borderRadius(8)
        .backgroundColor(Color.White)
        .shadow({ radius: 28, color: '#24000000', offsetY: 10 })
        .scale({ x: this.celebrationScale, y: this.celebrationScale })
        .opacity(this.celebrationOpacity)
      }
    }
    .width('100%')
    .height('100%')
  }

  private startTimer(): void {
    this.stopTimer();
    this.timerId = setInterval(() => {
      if (!this.completed) {
        this.elapsedSeconds++;
      }
    }, 1000);
  }

  private stopTimer(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private selectCell(index: number): void {
    if (this.completed || this.puzzle[index] !== 0 || this.cellStates[index] === 1) {
      return;
    }
    this.selectedIndex = index;
    this.feedbackState = 0;
    this.feedbackText = '选择一个数字填写';
  }

  private enterNumber(value: number): void {
    if (this.selectedIndex < 0 || this.puzzle[this.selectedIndex] !== 0 ||
      this.cellStates[this.selectedIndex] === 1) {
      this.feedbackState = 2;
      this.feedbackText = '请先选择一个可填写的空格';
      return;
    }

    const board: Array<number> = this.board.slice();
    const states: Array<number> = this.cellStates.slice();
    board[this.selectedIndex] = value;
    if (SudokuEngine.isCorrect(this.solution, this.selectedIndex, value)) {
      states[this.selectedIndex] = 1;
      this.feedbackState = 1;
      this.feedbackText = '填写正确';
    } else {
      states[this.selectedIndex] = 2;
      this.feedbackState = 2;
      this.feedbackText = '这个数字不正确，可以清除后重试';
    }
    this.board = board;
    this.cellStates = states;

    if (SudokuEngine.isComplete(this.board, this.solution)) {
      this.finishGame();
    }
  }

  private clearSelectedCell(): void {
    if (!this.canClearSelectedCell()) {
      return;
    }
    const board: Array<number> = this.board.slice();
    const states: Array<number> = this.cellStates.slice();
    board[this.selectedIndex] = 0;
    states[this.selectedIndex] = 0;
    this.board = board;
    this.cellStates = states;
    this.feedbackState = 0;
    this.feedbackText = '已清除，请重新填写';
  }

  private canClearSelectedCell(): boolean {
    return this.selectedIndex >= 0 && this.puzzle[this.selectedIndex] === 0 &&
      this.board[this.selectedIndex] !== 0 && this.cellStates[this.selectedIndex] !== 1;
  }

  private finishGame(): void {
    this.completed = true;
    this.stopTimer();
    this.celebrationOpacity = 1;
    animateTo({ duration: 520, curve: Curve.Friction }, () => {
      this.celebrationScale = 1;
    });
  }

  private requestExit(): void {
    promptAction.showDialog({
      title: '退出本局？',
      message: '退出后本局内容不会保留，确定还要退出吗？',
      buttons: [
        { text: '继续游戏', color: '#5E5E59' },
        { text: '退出', color: '#B34A4A' }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.stopTimer();
        router.back();
      }
    });
  }

  private difficultyLabel(): string {
    if (this.difficulty === SudokuDifficulty.MEDIUM) {
      return '中等难度';
    }
    if (this.difficulty === SudokuDifficulty.HARD) {
      return '复杂难度';
    }
    return '简单难度';
  }

  private formatTime(): string {
    const minutes: number = Math.floor(this.elapsedSeconds / 60);
    const seconds: number = this.elapsedSeconds % 60;
    return `${minutes < 10 ? '0' : ''}${minutes}:${seconds < 10 ? '0' : ''}${seconds}`;
  }

  private cellBackgroundColor(index: number): ResourceColor {
    if (this.cellStates[index] === 2) {
      return '#F4DDDA';
    }
    if (this.cellStates[index] === 1) {
      return '#DFEADF';
    }
    if (index === this.selectedIndex) {
      return '#DDE4E8';
    }
    if (this.selectedIndex >= 0 && this.isRelatedCell(index, this.selectedIndex)) {
      return '#F0F0EC';
    }
    return this.puzzle[index] !== 0 ? '#F5F5F1' : Color.White;
  }

  private cellFontColor(index: number): ResourceColor {
    if (this.cellStates[index] === 2) {
      return '#A33F3F';
    }
    if (this.cellStates[index] === 1) {
      return '#31563A';
    }
    return this.puzzle[index] !== 0 ? '#171717' : '#334B5A';
  }

  private feedbackColor(): ResourceColor {
    if (this.feedbackState === 1) {
      return '#3D6948';
    }
    if (this.feedbackState === 2) {
      return '#A33F3F';
    }
    return '#70706A';
  }

  private isRelatedCell(first: number, second: number): boolean {
    const firstRow: number = Math.floor(first / 9);
    const firstColumn: number = first % 9;
    const secondRow: number = Math.floor(second / 9);
    const secondColumn: number = second % 9;
    return firstRow === secondRow || firstColumn === secondColumn ||
      (Math.floor(firstRow / 3) === Math.floor(secondRow / 3) &&
        Math.floor(firstColumn / 3) === Math.floor(secondColumn / 3));
  }

  private cellBorderWidth(index: number): EdgeWidths {
    const row: number = Math.floor(index / 9);
    const column: number = index % 9;
    return {
      left: column % 3 === 0 ? 1.5 : 0.35,
      right: column === 8 || column % 3 === 2 ? 1.5 : 0.35,
      top: row % 3 === 0 ? 1.5 : 0.35,
      bottom: row === 8 || row % 3 === 2 ? 1.5 : 0.35
    };
  }
}