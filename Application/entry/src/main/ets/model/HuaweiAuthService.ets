import { cloudFunction } from '@kit.CloudFoundationKit';
import { AppSession } from './UserSession';

export interface HuaweiAuthLoginResponse {
  success: boolean;
  message?: string;
  sessionToken?: string;
  userId?: string;
  expiresAt?: number;
  code?: number;
}

const CLIENT_ID: string = '6917614164146412817';
const LOGIN_FUNCTION_NAME: string = 'login-with-huawei';
const LOGIN_FUNCTION_VERSION: string = '$latest';
const LOGIN_FUNCTION_TIMEOUT_MS: number = 15 * 1000;

export class HuaweiAuthService {
  static async loginWithAuthorizationCode(code: string): Promise<AppSession> {
    if (!code) {
      throw new Error('Authorization Code 为空');
    }

    try {
      const response = await cloudFunction.call({
        name: LOGIN_FUNCTION_NAME,
        version: LOGIN_FUNCTION_VERSION,
        timeout: LOGIN_FUNCTION_TIMEOUT_MS,
        data: {
          code,
          clientId: CLIENT_ID
        }
      });

      return HuaweiAuthService.parseLoginResponse(response.result);
    } catch (error) {
      if (error instanceof Error) {
        throw new Error(HuaweiAuthService.normalizeErrorMessage(error.message));
      }
      throw new Error('华为账号登录失败');
    }
  }

  private static parseLoginResponse(result: Object | string | undefined): AppSession {
    const responseBody = HuaweiAuthService.parseResponseBody(result);

    if (responseBody?.code && !responseBody.success) {
      throw new Error(responseBody.message || `登录服务返回错误 ${responseBody.code}`);
    }

    if (!responseBody?.success || !responseBody.sessionToken || !responseBody.userId) {
      throw new Error(responseBody?.message || '华为账号登录失败');
    }

    return {
      sessionToken: responseBody.sessionToken,
      userId: responseBody.userId,
      expiresAt: responseBody.expiresAt || Date.now() + 60 * 60 * 1000
    };
  }

  private static parseResponseBody(result: Object | string | undefined): HuaweiAuthLoginResponse | undefined {
    if (!result) {
      return undefined;
    }

    if (typeof result === 'object') {
      return result as HuaweiAuthLoginResponse;
    }

    try {
      return JSON.parse(result) as HuaweiAuthLoginResponse;
    } catch (error) {
      throw new Error(`登录服务返回了无法解析的响应: ${result}`);
    }
  }

  private static normalizeErrorMessage(message: string): string {
    if (!message) {
      return '华为账号登录失败';
    }

    if (message.includes('Failed to connect') || message.includes('Unable to resolve host')) {
      return '无法连接到登录服务，请检查云函数地址和网络';
    }

    if (message.includes('timeout') || message.includes('Timeout')) {
      return '登录服务请求超时，请稍后重试';
    }

    if (message.includes('Function') && message.includes('not exist')) {
      return '云函数不存在，请检查函数名和版本号';
    }

    return message;
  }
}
