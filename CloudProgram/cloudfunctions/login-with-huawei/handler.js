const path = require('path');
const { AGCClient, CredentialParser } = require('@agconnect/common-server');

const credentialPath = path.join(__dirname, 'agc-apiclient-quietgrid.json');
const credential = CredentialParser.toCredential(credentialPath);

AGCClient.initialize(credential, 'quietgrid-cloud-functions', 'CN');
const https = require('https');
const crypto = require('crypto');

const TOKEN_URL = 'https://oauth-login.cloud.huawei.com/oauth2/v3/token';
const TOKEN_INFO_URL =
  'https://oauth-api.cloud.huawei.com/rest.php?nsp_fmt=JSON&nsp_svc=huawei.oauth2.user.getTokenInfo';
const DEFAULT_CLIENT_ID = '6917614164146412817';

function parseEventPayload(event) {
  if (!event) {
    return {};
  }

  if (event.request && typeof event.request === 'object') {
    if (typeof event.request.body === 'string') {
      return JSON.parse(event.request.body);
    }

    if (event.request.body && typeof event.request.body === 'object') {
      return event.request.body;
    }

    if (event.request.data && typeof event.request.data === 'object') {
      return event.request.data;
    }
  }

  if (typeof event === 'string') {
    return JSON.parse(event);
  }

  if (typeof event.body === 'string') {
    return JSON.parse(event.body);
  }

  if (event.body && typeof event.body === 'object') {
    return event.body;
  }

  return event;
}

function request(url, method, headers, body) {
  return new Promise((resolve, reject) => {
    const requestOptions = new URL(url);
    requestOptions.method = method;
    requestOptions.headers = headers;

    const req = https.request(requestOptions, (res) => {
      let rawData = '';

      res.setEncoding('utf8');
      res.on('data', (chunk) => {
        rawData += chunk;
      });
      res.on('end', () => {
        resolve({
          statusCode: res.statusCode || 500,
          body: rawData
        });
      });
    });

    req.on('error', (error) => {
      reject(error);
    });
    req.setTimeout(15000, () => {
      req.destroy(new Error('请求华为账号服务超时'));
    });

    if (body) {
      req.write(body);
    }
    req.end();
  });
}

async function requestJson(url, method, headers, body) {
  const response = await request(url, method, headers, body);
  const responseText = response.body || '';

  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw new Error(`华为账号服务返回 ${response.statusCode}: ${responseText}`);
  }

  try {
    return JSON.parse(responseText);
  } catch (error) {
    throw new Error(`华为账号服务返回了非 JSON 数据: ${responseText}`);
  }
}

async function exchangeAuthorizationCode(code, clientId, clientSecret) {
  const formBody = new URLSearchParams({
    grant_type: 'authorization_code',
    code,
    client_id: clientId,
    client_secret: clientSecret,
    supportAlg: 'PS256'
  }).toString();

  return requestJson(TOKEN_URL, 'POST', {
    'Content-Type': 'application/x-www-form-urlencoded',
    'Content-Length': Buffer.byteLength(formBody)
  }, formBody);
}

async function queryTokenInfo(accessToken) {
  const formBody = new URLSearchParams({
    access_token: accessToken,
    open_id: 'OPENID'
  }).toString();

  return requestJson(TOKEN_INFO_URL, 'POST', {
    'Content-Type': 'application/x-www-form-urlencoded',
    'Content-Length': Buffer.byteLength(formBody)
  }, formBody);
}

function buildUserId(stableIdentity, identityHmacSecret) {
  return crypto.createHmac('sha256', identityHmacSecret)
    .update(stableIdentity)
    .digest('hex');
}

function buildSessionToken() {
  return crypto.randomBytes(32).toString('hex');
}

function failure(code, message) {
  return {
    code,
    message
  };
}

function getEnv(context, key) {
  if (context && context.env && context.env[key] !== undefined) {
    return context.env[key];
  }

  return process.env[key];
}

function logInfo(logger, message) {
  if (logger && typeof logger.info === 'function') {
    logger.info(message);
  }
}

async function executeLoginWithHuawei(event, context, logger) {
  logInfo(logger, 'loginWithHuawei invoked');

  try {
    const payload = parseEventPayload(event);
    const code = typeof payload.code === 'string' ? payload.code.trim() : '';
    const requestClientId = typeof payload.clientId === 'string' ? payload.clientId.trim() : '';

    if (!code) {
      return failure(400, '缺少 Authorization Code');
    }

    const expectedClientId = getEnv(context, 'HUAWEI_CLIENT_ID') || DEFAULT_CLIENT_ID;
    if (requestClientId && requestClientId !== expectedClientId) {
      return failure(400, '客户端 Client ID 不匹配');
    }

    const clientSecret = getEnv(context, 'HUAWEI_CLIENT_SECRET');
    if (!clientSecret) {
      return failure(500, '云函数未配置 HUAWEI_CLIENT_SECRET');
    }

    const identityHmacSecret = getEnv(context, 'IDENTITY_HMAC_SECRET') || clientSecret;
    const tokenResult = await exchangeAuthorizationCode(code, expectedClientId, clientSecret);

    if (!tokenResult.access_token) {
      return failure(401, '华为账号服务未返回 access_token');
    }

    const tokenInfo = await queryTokenInfo(tokenResult.access_token);
    if (tokenInfo.client_id !== expectedClientId) {
      return failure(401, 'TokenInfo 中的 client_id 不匹配');
    }

    const stableIdentity = tokenInfo.union_id || tokenInfo.open_id;
    if (!stableIdentity) {
      return failure(401, '未获取到 union_id 或 open_id');
    }

    const expiresAt = Date.now() + 60 * 60 * 1000;
    const userId = buildUserId(stableIdentity, identityHmacSecret);
    const sessionToken = buildSessionToken();

    return {
      success: true,
      sessionToken,
      userId,
      expiresAt
    };
  } catch (error) {
    const message = error instanceof Error ? error.message : '华为账号登录处理失败';
    return failure(500, message);
  }
}

function handleLoginWithHuawei(event, context, callback, logger) {
  executeLoginWithHuawei(event, context, logger)
    .then((result) => {
      callback(result);
    })
    .catch((error) => {
      const message = error instanceof Error ? error.message : '华为账号登录处理失败';
      callback(failure(500, message));
    });
}

exports.myHandler = handleLoginWithHuawei;
exports.handler = handleLoginWithHuawei;