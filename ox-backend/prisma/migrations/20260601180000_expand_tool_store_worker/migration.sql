-- AlterTable
ALTER TABLE "Tool" ADD COLUMN     "description" TEXT,
ADD COLUMN     "brand" TEXT,
ADD COLUMN     "productCode" TEXT,
ADD COLUMN     "price" DECIMAL(10,2),
ADD COLUMN     "stock" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "active" BOOLEAN NOT NULL DEFAULT true;

-- AlterTable
ALTER TABLE "tool_requisition_items" ADD COLUMN     "toolId" TEXT;

-- CreateIndex
CREATE INDEX "Tool_active_categoryId_idx" ON "Tool"("active", "categoryId");

-- CreateIndex
CREATE INDEX "tool_requisition_items_toolId_idx" ON "tool_requisition_items"("toolId");

-- AddForeignKey
ALTER TABLE "tool_requisition_items" ADD CONSTRAINT "tool_requisition_items_toolId_fkey" FOREIGN KEY ("toolId") REFERENCES "Tool"("id") ON DELETE SET NULL ON UPDATE CASCADE;
