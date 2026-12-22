import type { Metadata } from "next";
import type { ReactNode } from "react";

import DatabaseStatusFooter from "./database-status-footer";
import Providers from "./providers";

export const metadata: Metadata = {
  title: "baozi-food",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body>
        <Providers>
          {children}
          <DatabaseStatusFooter />
        </Providers>
      </body>
    </html>
  );
}
