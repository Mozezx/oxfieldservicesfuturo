-- CreateEnum
CREATE TYPE "ToolRequisitionStatus" AS ENUM ('PENDING_APPROVAL', 'APPROVED', 'REJECTED', 'DELIVERED');

-- CreateTable
CREATE TABLE "tool_requisitions" (
    "id" TEXT NOT NULL,
    "workerId" TEXT NOT NULL,
    "status" "ToolRequisitionStatus" NOT NULL DEFAULT 'PENDING_APPROVAL',
    "notes" TEXT,
    "reviewedAt" TIMESTAMP(3),
    "reviewedById" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "tool_requisitions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "tool_requisition_items" (
    "id" TEXT NOT NULL,
    "requisitionId" TEXT NOT NULL,
    "productCode" TEXT,
    "productName" TEXT NOT NULL,
    "quantity" INTEGER NOT NULL,
    "unitPrice" DECIMAL(10,2) NOT NULL,
    "lineTotal" DECIMAL(10,2) NOT NULL,

    CONSTRAINT "tool_requisition_items_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "tool_requisitions_workerId_status_idx" ON "tool_requisitions"("workerId", "status");

-- CreateIndex
CREATE INDEX "tool_requisitions_status_createdAt_idx" ON "tool_requisitions"("status", "createdAt");

-- CreateIndex
CREATE INDEX "tool_requisition_items_requisitionId_idx" ON "tool_requisition_items"("requisitionId");

-- AddForeignKey
ALTER TABLE "tool_requisitions" ADD CONSTRAINT "tool_requisitions_workerId_fkey" FOREIGN KEY ("workerId") REFERENCES "Worker"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "tool_requisitions" ADD CONSTRAINT "tool_requisitions_reviewedById_fkey" FOREIGN KEY ("reviewedById") REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "tool_requisition_items" ADD CONSTRAINT "tool_requisition_items_requisitionId_fkey" FOREIGN KEY ("requisitionId") REFERENCES "tool_requisitions"("id") ON DELETE CASCADE ON UPDATE CASCADE;
