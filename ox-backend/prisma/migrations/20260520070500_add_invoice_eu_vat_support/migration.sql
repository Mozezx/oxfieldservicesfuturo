-- AlterTable
ALTER TABLE "Invoice"
  ADD COLUMN "clientCountry" TEXT NOT NULL DEFAULT 'PT',
  ADD COLUMN "clientIsBusiness" BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN "vatValidatedAt" TIMESTAMP(3),
  ADD COLUMN "vatValid" BOOLEAN,
  ADD COLUMN "vatValidationName" TEXT;
