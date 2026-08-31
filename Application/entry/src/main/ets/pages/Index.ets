import { router } from '@kit.ArkUI';
import { UserMode, UserSession } from '../model/UserSession';

@Entry
@Component
struct Index {
  @State private userLabel: string = '';

  aboutToAppear(): void {
    if (!UserSession.getInstance().hasEntered()) {
      router.replaceUrl({ url: 'pages/Login' });
      return;
    }
    this.userLabel = UserSession.getInstance().getMode() === UserMode.HUAWEI ? '华为账号' : '访客模式';
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('静格')
            .fontSize(34)
            .fontWeight(FontWeight.Bold)
            .fontColor('#181816')
          Text('极简益智游戏')
            .fontSize(13)
            .fontColor('#7A7A74')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Button(this.userLabel)
          .height(38)
          .fontSize(13)
          .fontColor('#555550')
          .backgroundColor('#ECECE7')
          .borderRadius(6)
          .onClick(() => {
            this.leaveAccount();
          })
      }
      .width('100%')

      Column() {
        Row() {
          Grid() {
            ForEach([8, 0, 6, 0, 4, 0, 2, 0, 9], (value: number, index: number) => {
              GridItem() {
                Text(value === 0 ? '' : `${value}`)
                  .width('100%')
                  .height('100%')
                  .textAlign(TextAlign.Center)
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#262624')
              }
              .border({ width: 0.5, color: '#BDBDB6' })
            }, (value: number, index: number) => `${index}-${value}`)
          }
          .columnsTemplate('repeat(3, 1fr)')
          .rowsTemplate('repeat(3, 1fr)')
          .width(116)
          .height(116)
          .backgroundColor('#F5F5F1')
          .border({ width: 2, color: '#262624' })

          Column() {
            Text('数独')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor('#191917')
            Text('逻辑 · 专注 · 唯一解')
              .fontSize(13)
              .fontColor('#777771')
              .margin({ top: 8 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          .margin({ left: 22 })
        }
        .width('100%')

        Button('开始')
          .width('100%')
          .height(52)
          .margin({ top: 28 })
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .backgroundColor('#181818')
          .borderRadius(6)
          .onClick(() => {
            router.pushUrl({ url: 'pages/SudokuStart' });
          })
      }
      .width('100%')
      .padding(22)
      .margin({ top: 48 })
      .border({ width: 1, color: '#D8D8D2' })
      .borderRadius(8)
      .backgroundColor(Color.White)

      Text('更多游戏，保持简单。')
        .fontSize(13)
        .fontColor('#A0A09A')
        .margin({ top: 22 })

      Blank()
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 28, bottom: 24 })
    .backgroundColor('#F8F8F5')
  }

  private async leaveAccount(): Promise<void> {
    await UserSession.getInstance().clear();
    router.replaceUrl({ url: 'pages/Login' });
  }
}