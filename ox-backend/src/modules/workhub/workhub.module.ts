import { Module } from '@nestjs/common';
import { SuppliersModule } from './suppliers/suppliers.module';
import { CategoriesModule } from './categories/categories.module';
import { MaterialsModule } from './materials/materials.module';
import { CartModule } from './cart/cart.module';
import { OrdersModule } from './orders/orders.module';

@Module({
  imports: [
    SuppliersModule,
    CategoriesModule,
    MaterialsModule,
    CartModule,
    OrdersModule,
  ],
  exports: [SuppliersModule, CategoriesModule, MaterialsModule, CartModule, OrdersModule],
})
export class WorkhubModule {}
