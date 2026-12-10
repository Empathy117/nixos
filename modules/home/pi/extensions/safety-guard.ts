/**
 * Safety Guard Extension
 *
 * Lightweight guardrail for Pi's default-open tool loop:
 * - Prompts before destructive bash commands (rm -rf, sudo, force-push, hard reset, etc.)
 * - Prompts before writing/editing sensitive or generated paths (.env, .git/, SSH keys, etc.)
 * - Blocks by default in non-interactive mode.
 */

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const DANGEROUS_BASH_PATTERNS = [
	/\brm\s+(-[a-z]*r[a-z]*f|-[a-z]*f[a-z]*r|--recursive\b)/i,
	/\bsudo\b/i,
	/\b(chmod|chown)\b.*\b777\b/i,
	/\bgit\s+push\b.*(\s--force\b|\s-f\b|\s--force-with-lease\b)/i,
	/\bgit\s+reset\s+--hard\b/i,
	/\bgit\s+clean\s+-[a-z]*f/i,
	/\b(mkfs|dd\s+if=)/i,
];

const PROTECTED_PATH_PATTERNS = [
	/(^|\/)\.env($|\.(?!example$|template$|sample$))/i,
	/(^|\/)\.git(\/|$)/,
	/(^|\/)node_modules(\/|$)/,
	/(^|\/)\.ssh(\/|$)/,
	/(^|\/)(id_rsa|id_ed25519)(\.pub)?$/,
	/\.(pem|key)$/i,
];

export default function (pi: ExtensionAPI) {
	pi.on("tool_call", async (event, ctx) => {
		if (event.toolName === "bash") {
			const command = String(event.input.command ?? "");
			if (!DANGEROUS_BASH_PATTERNS.some((p) => p.test(command))) return undefined;

			if (!ctx.hasUI) {
				return { block: true, reason: "Dangerous command blocked (non-interactive mode)" };
			}

			const choice = await ctx.ui.select(`⚠️ Dangerous command:\n\n  ${command}\n\nAllow?`, ["No", "Yes"]);
			if (choice !== "Yes") {
				return { block: true, reason: "Blocked by safety-guard extension" };
			}
			return undefined;
		}

		if (event.toolName === "write" || event.toolName === "edit") {
			const targetPath = String(event.input.path ?? "");
			if (!PROTECTED_PATH_PATTERNS.some((p) => p.test(targetPath))) return undefined;

			if (!ctx.hasUI) {
				return { block: true, reason: `Protected path "${targetPath}" blocked (non-interactive mode)` };
			}

			const choice = await ctx.ui.select(
				`⚠️ Protected path (${event.toolName}):\n\n  ${targetPath}\n\nAllow modification?`,
				["No", "Yes"],
			);
			if (choice !== "Yes") {
				return { block: true, reason: `Blocked by safety-guard: "${targetPath}" is protected` };
			}
			return undefined;
		}

		return undefined;
	});
}
