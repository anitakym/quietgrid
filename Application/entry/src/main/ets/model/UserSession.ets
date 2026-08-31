import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

export enum UserMode {
  NONE = '',
  HUAWEI = 'huawei',
  GUEST = 'guest'
}

export interface AppSession {
  sessionToken: string;
  userId: string;
  expiresAt: number;
}

const STORE_NAME: string = 'puzzle_user_session';
const MODE_KEY: string = 'user_mode';
const SESSION_TOKEN_KEY: string = 'app_session_token';
const USER_ID_KEY: string = 'app_user_id';
const SESSION_EXPIRES_AT_KEY: string = 'app_session_expires_at';

export class UserSession {
  private static instance: UserSession = new UserSession();
  private store: preferences.Preferences | undefined;
  private mode: UserMode = UserMode.NONE;
  private sessionToken: string = '';
  private userId: string = '';
  private expiresAt: number = 0;

  static getInstance(): UserSession {
    return UserSession.instance;
  }

  async initialize(context: common.Context): Promise<void> {
    this.store = await preferences.getPreferences(context, STORE_NAME);
    const storedMode: string = this.store.getSync(MODE_KEY, '') as string;
    this.mode = storedMode === UserMode.HUAWEI || storedMode === UserMode.GUEST ?
      storedMode as UserMode : UserMode.NONE;

    this.sessionToken = this.store.getSync(SESSION_TOKEN_KEY, '') as string;
    this.userId = this.store.getSync(USER_ID_KEY, '') as string;
    this.expiresAt = Number(this.store.getSync(SESSION_EXPIRES_AT_KEY, 0));
  }

  hasEntered(): boolean {
    return this.mode === UserMode.GUEST || this.isHuaweiSessionValid();
  }

  getMode(): UserMode {
    return this.mode;
  }

  getSession(): AppSession | undefined {
    if (!this.sessionToken || !this.userId) {
      return undefined;
    }
    return {
      sessionToken: this.sessionToken,
      userId: this.userId,
      expiresAt: this.expiresAt
    };
  }

  isHuaweiSessionValid(): boolean {
    if (this.mode !== UserMode.HUAWEI) {
      return false;
    }
    if (!this.sessionToken || !this.userId) {
      return false;
    }
    return this.expiresAt > Date.now();
  }

  async enterAsHuaweiUser(session: AppSession): Promise<void> {
    if (!session.sessionToken || !session.userId || session.expiresAt <= Date.now()) {
      throw new Error('登录服务返回了无效会话');
    }
    await this.saveMode(UserMode.HUAWEI, session);
  }

  async enterAsGuest(): Promise<void> {
    await this.saveMode(UserMode.GUEST);
  }

  async clear(): Promise<void> {
    await this.saveMode(UserMode.NONE);
  }

  private async saveMode(mode: UserMode, session?: AppSession): Promise<void> {
    if (!this.store) {
      throw new Error('用户会话尚未初始化');
    }
    if (mode === UserMode.NONE) {
      this.store.deleteSync(MODE_KEY);
      this.store.deleteSync(SESSION_TOKEN_KEY);
      this.store.deleteSync(USER_ID_KEY);
      this.store.deleteSync(SESSION_EXPIRES_AT_KEY);
    } else {
      this.store.putSync(MODE_KEY, mode);
      if (mode === UserMode.HUAWEI) {
        if (!session) {
          throw new Error('缺少华为账号会话');
        }
        this.store.putSync(SESSION_TOKEN_KEY, session.sessionToken);
        this.store.putSync(USER_ID_KEY, session.userId);
        this.store.putSync(SESSION_EXPIRES_AT_KEY, session.expiresAt);
      } else {
        this.store.deleteSync(SESSION_TOKEN_KEY);
        this.store.deleteSync(USER_ID_KEY);
        this.store.deleteSync(SESSION_EXPIRES_AT_KEY);
      }
    }
    await this.store.flush();
    this.mode = mode;
    this.sessionToken = session?.sessionToken || '';
    this.userId = session?.userId || '';
    this.expiresAt = session?.expiresAt || 0;
  }
}