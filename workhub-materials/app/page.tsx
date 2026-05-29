import PublicLayout from './(public)/layout';
import HomePage from './(public)/page';

// Root page — wraps (public)/page with the public layout (Header + footer)
export default function RootPage() {
  return (
    <PublicLayout>
      <HomePage />
    </PublicLayout>
  );
}
