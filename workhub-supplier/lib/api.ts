import axios from 'axios';

export const api = axios.create({
  baseURL: process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:3000',
  headers: { 'Content-Type': 'application/json' },
});

api.interceptors.request.use(config => {
  if (typeof window !== 'undefined') {
    const token = localStorage.getItem('wh_token');
    if (token) config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

// Categories
export const getCategories = () =>
  api.get('/workhub/categories').then(r => r.data);

// Materials
export const getMaterial = (id: string) =>
  api.get(`/workhub/materials/${id}`).then(r => r.data);

export const getMaterialsBySupplier = (supplierId: string, params = {}) =>
  api.get(`/workhub/materials/supplier/${supplierId}`, { params }).then(r => r.data);

// Suppliers
export const registerSupplier = (data: unknown) =>
  api.post('/workhub/suppliers', data).then(r => r.data);

export const getMySupplier = () =>
  api.get('/workhub/suppliers/me').then(r => r.data);

export const updateSupplier = (id: string, data: unknown) =>
  api.patch(`/workhub/suppliers/${id}`, data).then(r => r.data);

export const getSupplierEarnings = (id: string) =>
  api.get(`/workhub/suppliers/${id}/earnings`).then(r => r.data);

export const startStripeOnboarding = () =>
  api.post('/workhub/suppliers/stripe/onboard').then(r => r.data);

// Orders
export const getSupplierOrders = (supplierId: string, page = 1) =>
  api.get(`/workhub/orders/supplier/${supplierId}`, { params: { page } }).then(r => r.data);

export const updateOrderStatus = (id: string, status: string) =>
  api.patch(`/workhub/orders/${id}/status`, { status }).then(r => r.data);
