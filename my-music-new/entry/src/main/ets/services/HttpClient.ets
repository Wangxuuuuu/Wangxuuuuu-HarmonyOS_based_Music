import { http } from '@kit.NetworkKit';
import { ApiResponse } from '../models/Common';

/**
 * HTTP请求配置
 */
export interface RequestConfig {
  url: string;
  method?: 'GET' | 'POST' | 'PUT' | 'DELETE' | 'PATCH';
  params?: Record<string, string | number>;
  data?: Object;
  headers?: Record<string, string>;
  timeout?: number;
}

/**
 * HTTP客户端类
 */
export class HttpClient {
  private static instance: HttpClient;
  private baseURL: string = 'http://10.0.2.2:3000/api/v1';
  private defaultHeaders: Record<string, string> = {
    'Content-Type': 'application/json',
  };
  private token: string = '';

  private constructor() {
    // 在构造函数中输出当前配置
    console.log('HttpClient: 初始化, baseURL:', this.baseURL);
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): HttpClient {
    if (!HttpClient.instance) {
      HttpClient.instance = new HttpClient();
    }
    return HttpClient.instance;
  }

  /**
   * 设置基础URL
   */
  public setBaseURL(url: string): void {
    this.baseURL = url;
  }

  /**
   * 设置认证令牌
   */
  public setToken(token: string): void {
    this.token = token;
    if (token) {
      this.defaultHeaders['Authorization'] = `Bearer ${token}`;
    } else {
      // 创建新的headers对象，不包含Authorization
      const newHeaders: Record<string, string> = {};
      const keys = Object.keys(this.defaultHeaders);
      for (let i = 0; i < keys.length; i++) {
        const key = keys[i];
        if (key !== 'Authorization') {
          newHeaders[key] = this.defaultHeaders[key];
        }
      }
      this.defaultHeaders = newHeaders;
    }
  }

  /**
   * 获取当前令牌
   */
  public getToken(): string {
    return this.token;
  }

  /**
   * 发送请求
   */
  public async request<T = Object>(config: RequestConfig): Promise<ApiResponse<T>> {
    try {
      const url = this.buildURL(config.url, config.params);
      console.log('HttpClient: 发送请求 -', config.method || 'GET', url);
      
      // 合并headers
      const headers: Record<string, string> = {};
      const defaultKeys = Object.keys(this.defaultHeaders);
      for (let i = 0; i < defaultKeys.length; i++) {
        const key = defaultKeys[i];
        headers[key] = this.defaultHeaders[key];
      }
      if (config.headers) {
        const configKeys = Object.keys(config.headers);
        for (let i = 0; i < configKeys.length; i++) {
          const key = configKeys[i];
          headers[key] = config.headers[key];
        }
      }
      
      const httpRequest = http.createHttp();
      
      const requestOptions: http.HttpRequestOptions = {
        method: (config.method || 'GET') as http.RequestMethod,
        header: headers,
        extraData: config.data ? JSON.stringify(config.data) : undefined,
        expectDataType: http.HttpDataType.OBJECT,
        usingCache: false,
        priority: 1,
        connectTimeout: config.timeout || 10000,
        readTimeout: config.timeout || 10000
      };

      console.log('HttpClient: 请求选项:', JSON.stringify(requestOptions));
      const response = await httpRequest.request(url, requestOptions);
      console.log('HttpClient: 收到响应 - 状态码:', response.responseCode);
      console.log('HttpClient: 响应数据类型:', typeof response.result);
      
      if (response.responseCode === 200) {
        let data: Object;
        
        if (typeof response.result === 'object') {
          data = response.result as Object;
        } else {
          try {
            data = JSON.parse(response.result as string) as Object;
          } catch (parseError) {
            console.error('HttpClient: JSON解析失败:', parseError);
            throw new Error(`JSON Parse Error: ${parseError}`);
          }
        }
        
        console.log('HttpClient: 解析后的数据:', JSON.stringify(data));
        return data as ApiResponse<T>;
      } else {
        const error = new Error(`HTTP ${response.responseCode}: ${response.result}`);
        console.error('HttpClient: HTTP错误:', error.message);
        throw error;
      }
    } catch (error) {
      console.error('HttpClient: 请求异常:', error);
      console.error('HttpClient: 错误详情:', JSON.stringify(error));
      const errorMessage = (error as Error).message || 'HTTP request failed';
      const httpError = new Error(errorMessage);
      throw httpError;
    }
  }

  /**
   * GET请求
   */
  public async get<T = Object>(url: string, params?: Record<string, string | number>, headers?: Record<string, string>): Promise<ApiResponse<T>> {
    return this.request<T>({
      url,
      method: 'GET',
      params,
      headers
    });
  }

  /**
   * POST请求
   */
  public async post<T = Object>(url: string, data?: Object, headers?: Record<string, string>): Promise<ApiResponse<T>> {
    return this.request<T>({
      url,
      method: 'POST',
      data,
      headers
    });
  }

  /**
   * PUT请求
   */
  public async put<T = Object>(url: string, data?: Object, headers?: Record<string, string>): Promise<ApiResponse<T>> {
    return this.request<T>({
      url,
      method: 'PUT',
      data,
      headers
    });
  }

  /**
   * DELETE请求
   */
  public async delete<T = Object>(url: string, headers?: Record<string, string>): Promise<ApiResponse<T>> {
    return this.request<T>({
      url,
      method: 'DELETE',
      headers
    });
  }

  /**
   * 构建完整URL
   */
  private buildURL(url: string, params?: Record<string, string | number>): string {
    let fullURL = url.startsWith('http') ? url : `${this.baseURL}${url}`;
    
    if (params) {
      // 手动构建查询参数字符串
      const queryParts: string[] = [];
      const keys = Object.keys(params);
      for (let i = 0; i < keys.length; i++) {
        const key = keys[i];
        const value = params[key];
        if (value !== undefined && value !== null) {
          queryParts.push(`${encodeURIComponent(key)}=${encodeURIComponent(String(value))}`);
        }
      }
      
      if (queryParts.length > 0) {
        const queryString = queryParts.join('&');
        fullURL += (fullURL.includes('?') ? '&' : '?') + queryString;
      }
    }
    
    return fullURL;
  }
} 