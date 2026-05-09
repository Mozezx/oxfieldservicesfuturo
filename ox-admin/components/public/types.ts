export type PublicProjectPhase = {
  id: string
  name: string
  status: string
  order: number
  evidences: Array<{ id: string; url: string; type: string; uploadedAt: string }>
  comments: Array<{ id: string; authorName: string; body: string; createdAt: string }>
}

export type PublicProjectPendingInvoice = {
  id: string
  number: string
  totalAmount: number
  dueDate: string | null
  status: string
  payToken: string
}

/** Evidence rows attached to the project (not to a phase); same shape as phase evidence. */
export type PublicDirectEvidence = {
  id: string
  url: string
  type: string
  uploadedAt: string
}

export type PublicProjectView = {
  title: string
  status: string
  /** Project address shown on the timeline header */
  location?: string | null
  /** ISO date when the project was created (used for "Created on" subtitle) */
  createdAt?: string | null
  clientDisplayName: string
  /** Display name of the organization running the project */
  organizationName?: string | null
  organizationLogo?: string | null
  phases: PublicProjectPhase[]
  /** Photos/videos uploaded at project level (worker app); shown on the public timeline */
  directEvidences?: PublicDirectEvidence[]
  pendingInvoices: PublicProjectPendingInvoice[]
}
