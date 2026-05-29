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
export const getMaterials = (params: Record<string, unknown> = {}) =>
  api.get('/workhub/materials', { params }).then(r => r.data);

export const getMaterial = (id: string) =>
  api.get(`/workhub/materials/${id}`).then(r => r.data);

export const getMaterialsBySupplier = (supplierId: string, params = {}) =>
  api.get(`/workhub/materials/supplier/${supplierId}`, { params }).then(r => r.data);

// Cart
export const getCart = () => api.get('/workhub/cart').then(r => r.data);
export const addCartItem = (data: { materialId: string; quantity: number }) =>
  api.post('/workhub/cart/items', data).then(r => r.data);
export const updateCartItem = (id: string, quantity: number) =>
  api.patch(`/workhub/cart/items/${id}`, { quantity }).then(r => r.data);
export const removeCartItem = (id: string) =>
  api.delete(`/workhub/cart/items/${id}`).then(r => r.data);
export const clearCart = () => api.delete('/workhub/cart').then(r => r.data);

// Suppliers (read-only — gestão de loja está no workhub-supplier)
export const getSuppliers = (params = {}) =>
  api.get('/workhub/suppliers', { params }).then(r => r.data);
export const getSupplier = (id: string) =>
  api.get(`/workhub/suppliers/${id}`).then(r => r.data);

// Orders (cliente)
export const createOrder = (data: unknown) =>
  api.post('/workhub/orders', data).then(r => r.data);
export const getMyOrders = (page = 1) =>
  api.get('/workhub/orders', { params: { page } }).then(r => r.data);
export const getOrder = (id: string) =>
  api.get(`/workhub/orders/${id}`).then(r => r.data);
