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

export type PublicProjectView = {
  title: string
  status: string
  clientDisplayName: string
  /** Display name of the organization running the project */
  organizationName?: string | null
  organizationLogo?: string | null
  phases: PublicProjectPhase[]
  pendingInvoices: PublicProjectPendingInvoice[]
}
