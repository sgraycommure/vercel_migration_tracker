"use client";

import Script from "next/script";
import { useRef, useState } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";

type GoogleIdentity = {
  initialize(options: {
    client_id: string;
    nonce: string;
    hd: string;
    callback: (response: { credential: string }) => void;
  }): void;
  renderButton(container: HTMLElement, options: { theme: "outline"; size: "large"; text: "signin_with" }): void;
};

export default function GoogleSignIn({ auth, clientId }: {
  auth: SupabaseClient["auth"];
  clientId: string;
}) {
  const button = useRef<HTMLDivElement>(null);
  const [problem, setProblem] = useState("");
  const [verifying, setVerifying] = useState(false);

  async function renderButton() {
    const identity = (window as Window & { google?: { accounts: { id: GoogleIdentity } } }).google?.accounts.id;
    const container = button.current;
    if (!identity || !container) {
      setProblem("Google sign-in could not load. Refresh to try again.");
      return;
    }

    const nonce = Array.from(crypto.getRandomValues(new Uint8Array(32)), byte => byte.toString(16).padStart(2, "0")).join("");
    const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(nonce));
    const hashedNonce = Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, "0")).join("");
    if (button.current !== container) return;

    identity.initialize({
      client_id: clientId,
      hd: "commure.com",
      nonce: hashedNonce,
      async callback({ credential }) {
        setProblem("");
        setVerifying(true);
        try {
          const { error } = await auth.signInWithIdToken({ provider: "google", token: credential, nonce });
          if (error) setProblem("Google sign-in could not be verified. Try again with your Commure account.");
        } catch {
          setProblem("Google sign-in could not finish. Try again.");
        } finally {
          setVerifying(false);
          if (button.current) void renderButton();
        }
      }
    });
    container.replaceChildren();
    identity.renderButton(container, { theme: "outline", size: "large", text: "signin_with" });
  }

  return <>
    <Script src="https://accounts.google.com/gsi/client" onReady={() => void renderButton()}
      onError={() => setProblem("Google sign-in could not load. Refresh to try again.")} />
    {problem && <p className="alert" role="alert">{problem}</p>}
    {verifying && <p role="status">Verifying your Google account…</p>}
    <div ref={button} hidden={verifying} />
  </>;
}
