import { router } from '@kit.ArkUI';
import { SudokuDifficulty } from '../model/SudokuEngine';

@Entry
@Component
struct SudokuStart {
  @State private selectedDifficulty: SudokuDifficulty = SudokuDifficulty.EASY;

  onBackPress(): boolean {
    this.leaveSudoku();
    return true;
  }

  build() {
    Column() {
      Row() {
        Button('返回')
          .height(40)
          .fontSize(14)
          .fontColor('#242424')
          .backgroundColor('#ECECE9')
          .borderRadius(6)
          .onClick(() => {
            this.leaveSudoku();
          })
      }
      .width('100%')

      Column() {
        Text('数独')
          .fontSize(44)
          .fontWeight(FontWeight.Bold)
          .fontColor('#151515')
          .margin({ bottom: 10 })

        Text('在安静的九宫格里，找到唯一答案。')
          .fontSize(16)
          .fontColor('#73736F')
          .margin({ bottom: 48 })

        Text('选择难度')
          .width('100%')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#4F4F4B')
          .margin({ bottom: 12 })

        this.difficultyOption(SudokuDifficulty.EASY, '简单', '45 个已知数字 · 适合热身')
        this.difficultyOption(SudokuDifficulty.MEDIUM, '中等', '35 个已知数字 · 需要推理')
        this.difficultyOption(SudokuDifficulty.HARD, '复杂', '29 个已知数字 · 更少提示')

        Button('开始游戏')
          .width('100%')
          .height(54)
          .margin({ top: 28 })
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .backgroundColor('#181818')
          .borderRadius(6)
          .onClick(() => {
            router.pushUrl({
              url: 'pages/SudokuGame',
              params: { difficulty: this.selectedDifficulty }
            });
          })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 20, bottom: 28 })
    .backgroundColor('#F7F7F4')
  }

  @Builder
  private difficultyOption(difficulty: SudokuDifficulty, title: string, description: string) {
    Row() {
      Column() {
        Text(title)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#20201E')
        Text(description)
          .fontSize(13)
          .fontColor('#74746F')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Circle()
        .width(20)
        .height(20)
        .fill(this.selectedDifficulty === difficulty ? '#20201E' : Color.Transparent)
        .stroke('#8B8B85')
        .strokeWidth(1)
    }
    .width('100%')
    .height(76)
    .padding({ left: 18, right: 18 })
    .margin({ bottom: 10 })
    .borderRadius(6)
    .border({
      width: this.selectedDifficulty === difficulty ? 2 : 1,
      color: this.selectedDifficulty === difficulty ? '#20201E' : '#D7D7D2'
    })
    .backgroundColor(this.selectedDifficulty === difficulty ? '#EEEEEA' : '#FFFFFF')
    .onClick(() => {
      this.selectedDifficulty = difficulty;
    })
  }

  private leaveSudoku(): void {
    router.back();
  }
}