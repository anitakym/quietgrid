import { LoginWithHuaweiIDButton, loginComponentManager } from '@kit.AccountKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { router } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { HuaweiAuthService } from '../model/HuaweiAuthService';
import { UserSession } from '../model/UserSession';

enum AccountErrorCode {
  LOGIN_OUT = 1001502001,
  NETWORK_ERROR = 1001502005,
  USER_CANCEL = 1001502012,
  REQUEST_REFUSED = 1001500002
}

@Entry
@Component
struct Login {
  @State private errorMessage: string = '';
  @State private isEntering: boolean = false;
  private controller: loginComponentManager.LoginWithHuaweiIDButtonController =
    new loginComponentManager.LoginWithHuaweiIDButtonController()
      .onClickLoginWithHuaweiIDButton((error: BusinessError,
        response: loginComponentManager.HuaweiIDCredential) => {
        this.handleHuaweiLogin(error, response);
      });

  aboutToAppear(): void {
    if (UserSession.getInstance().hasEntered()) {
      router.replaceUrl({ url: 'pages/Index' });
    }
  }

  build() {
    Column() {
      Column() {
        Grid() {
          ForEach([1, 2, 3, 4, 5, 6, 7, 8, 9], (value: number) => {
            GridItem() {
              Text(value === 5 ? '5' : '')
                .width('100%')
                .height('100%')
                .textAlign(TextAlign.Center)
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#1E1E1C')
            }
            .border({ width: 0.5, color: '#C9C9C3' })
          }, (value: number) => `${value}`)
        }
        .columnsTemplate('repeat(3, 1fr)')
        .rowsTemplate('repeat(3, 1fr)')
        .width(96)
        .height(96)
        .backgroundColor('#F1F1ED')
        .border({ width: 2, color: '#222220' })

        Text('静格')
          .fontSize(40)
          .fontWeight(FontWeight.Bold)
          .fontColor('#171715')
          .margin({ top: 28 })

        Text('一方安静，一点专注')
          .fontSize(15)
          .fontColor('#777771')
          .margin({ top: 8 })
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)

      Column() {
        LoginWithHuaweiIDButton({
          params: {
            style: loginComponentManager.Style.BUTTON_RED,
            extraStyle: {
              buttonStyle: new loginComponentManager.ButtonStyle().loadingStyle({ show: true })
            },
            borderRadius: 6,
            loginType: loginComponentManager.LoginType.ID,
            supportDarkMode: true
          },
          controller: this.controller
        })
        .height(50)

        Button('免登录体验')
          .width('100%')
          .height(50)
          .margin({ top: 12 })
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#242421')
          .backgroundColor('#E9E9E4')
          .borderRadius(6)
          .enabled(!this.isEntering)
          .onClick(() => {
            this.enterAsGuest();
          })

        if (this.errorMessage) {
          Text(this.errorMessage)
            .width('100%')
            .margin({ top: 14 })
            .fontSize(13)
            .fontColor('#A33F3F')
            .textAlign(TextAlign.Center)
        }

        Text('华为账号授权仅用于识别登录方式，不读取手机号。')
          .width('100%')
          .margin({ top: 18 })
          .fontSize(12)
          .fontColor('#8A8A84')
          .textAlign(TextAlign.Center)
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding({ left: 28, right: 28, top: 36, bottom: 32 })
    .backgroundColor('#F8F8F5')
  }

  private async handleHuaweiLogin(error: BusinessError,
    response: loginComponentManager.HuaweiIDCredential): Promise<void> {
    if (error) {
      hilog.error(0x0000, 'AccountKit', 'Login failed, code: %{public}d, message: %{public}s',
        error.code, error.message);
      this.controller.setEnabled(true);
      this.errorMessage = this.accountErrorMessage(error.code);
      return;
    }
    if (!response?.authorizationCode) {
      this.controller.setEnabled(true);
      this.errorMessage = '未获得账号授权，请重试';
      return;
    }

    this.isEntering = true;
    this.errorMessage = '';
    try {
      const session = await HuaweiAuthService.loginWithAuthorizationCode(response.authorizationCode);
      await UserSession.getInstance().enterAsHuaweiUser(session);
      router.replaceUrl({ url: 'pages/Index' });
    } catch (saveError) {
      this.errorMessage = saveError instanceof Error ? saveError.message : '登录状态保存失败';
      this.controller.setEnabled(true);
    } finally {
      this.isEntering = false;
    }
  }

  private async enterAsGuest(): Promise<void> {
    this.isEntering = true;
    this.errorMessage = '';
    try {
      await UserSession.getInstance().enterAsGuest();
      router.replaceUrl({ url: 'pages/Index' });
    } catch (error) {
      this.errorMessage = error instanceof Error ? error.message : '暂时无法进入';
    } finally {
      this.isEntering = false;
    }
  }

  private accountErrorMessage(code: number): string {
    if (code === AccountErrorCode.USER_CANCEL) {
      return '';
    }
    if (code === AccountErrorCode.NETWORK_ERROR) {
      return '网络不可用，请检查网络后重试';
    }
    if (code === AccountErrorCode.LOGIN_OUT) {
      return '请先登录设备上的华为账号';
    }
    if (code === AccountErrorCode.REQUEST_REFUSED) {
      return '正在处理登录，请稍候';
    }
    return `华为账号服务暂时不可用（错误码 ${code}），可先免登录体验`;
  }
}