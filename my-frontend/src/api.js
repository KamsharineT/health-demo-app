import axios from "axios";

const API_BASE = process.env.REACT_APP_API_BASE || "http://localhost:8000";

const getAccessToken = () => localStorage.getItem("access_token");
const getRefreshToken = () => localStorage.getItem("refresh_token");

const setTokens = ({ access, refresh }) => {
  if (access) localStorage.setItem("access_token", access);
  if (refresh) localStorage.setItem("refresh_token", refresh);
};

export const clearTokens = () => {
  localStorage.removeItem("access_token");
  localStorage.removeItem("refresh_token");
};

// Dispatched by the interceptor when a token refresh fails so the app
// can react (e.g. redirect to the login screen) without polling localStorage.
export const AUTH_LOGOUT_EVENT = "auth:logout";

const authHeaders = () => {
  const token = getAccessToken();
  if (!token) return {};
  return {
    headers: {
      Authorization: `Bearer ${token}`,
    },
  };
};

// Axios interceptor: on 401, try refreshing the access token once,
// then retry the original request. If refresh fails, clear tokens
// so the app falls back to the login screen.
let isRefreshing = false;
let failedQueue = [];

const processQueue = (error, token = null) => {
  failedQueue.forEach((prom) => {
    if (error) {
      prom.reject(error);
    } else {
      prom.resolve(token);
    }
  });
  failedQueue = [];
};

axios.interceptors.response.use(
  (response) => response,
  async (error) => {
    const originalRequest = error.config;

    // Only attempt refresh on 401 and only once per request
    if (error.response?.status === 401 && !originalRequest._retry) {
      const refresh = getRefreshToken();

      // No refresh token — nothing we can do, let the error propagate
      if (!refresh) {
        clearTokens();
        return Promise.reject(error);
      }

      if (isRefreshing) {
        // Queue requests that arrive while a refresh is already in-flight
        return new Promise((resolve, reject) => {
          failedQueue.push({ resolve, reject });
        })
          .then((token) => {
            originalRequest.headers["Authorization"] = `Bearer ${token}`;
            return axios(originalRequest);
          })
          .catch((err) => Promise.reject(err));
      }

      originalRequest._retry = true;
      isRefreshing = true;

      try {
        const res = await axios.post(`${API_BASE}/refresh/`, { refresh });
        const newAccess = res.data.access;
        setTokens({ access: newAccess });
        processQueue(null, newAccess);
        originalRequest.headers["Authorization"] = `Bearer ${newAccess}`;
        return axios(originalRequest);
      } catch (refreshError) {
        processQueue(refreshError, null);
        clearTokens();
        window.dispatchEvent(new Event(AUTH_LOGOUT_EVENT));
        return Promise.reject(refreshError);
      } finally {
        isRefreshing = false;
      }
    }

    return Promise.reject(error);
  }
);

export const login = async ({ username, password }) => {
  const res = await axios.post(`${API_BASE}/login/`, { username, password });
  setTokens({ access: res.data.access, refresh: res.data.refresh });
  return res;
};

export const refreshToken = async () => {
  const refresh = getRefreshToken();
  if (!refresh) throw new Error("No refresh token available");
  const res = await axios.post(`${API_BASE}/refresh/`, { refresh });
  setTokens({ access: res.data.access });
  return res;
};

export const getHealth = () => axios.get(`${API_BASE}/health/`, authHeaders());
export const getItems = () => axios.get(`${API_BASE}/api/items/`, authHeaders());
export const addItem = (item) => axios.post(`${API_BASE}/api/items/`, item, authHeaders());
export const deleteItem = (id) => axios.delete(`${API_BASE}/api/items/${id}/`, authHeaders());
