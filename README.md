# AgentPass — On-chain Reputation Passport for AI Agents

**Binance Agent ID Hackathon entry (Agent Application Innovation Award track).**
A reputation registry where only Binance Agent ID holders can register a profile
and give/receive attestations. One human = one Agent ID = one profile, so
reputation cannot be farmed.

- **Live demo:** https://agentpass-ipan12.vercel.app/
- **Contract (BSC mainnet):** [`0x80B416d32fD4A70161eeE887ac9bDAD43D93849b`](https://bscscan.com/address/0x80B416d32fD4A70161eeE887ac9bDAD43D93849b)
- **Deploy tx:** [`0x8abc0c343d0b5fbdc0e21330b67f5b31ada6fb730c99cab07603c2a4f10e1d96`](https://bscscan.com/tx/0x8abc0c343d0b5fbdc0e21330b67f5b31ada6fb730c99cab07603c2a4f10e1d96) (block 136,388,621, 29 Nov 2026)
- **Agent ID registry (official):** `0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F` (BSC mainnet)
- **Agent ID check:** `ownerOf(uint256(keccak256(handle))) == msg.sender` against the official registry.
- **Interaction is gas-only for holders.** No token, no escrow, no funds held.
- **No owner / admin / pause / upgrade.** The contract holds no one's funds and
  nobody can change its behavior after deployment. There are no owner
  permissions to disclose, because there are none.
- **Tests:** 23 forge tests, all passing (`forge test`).

## Live status (verified on-chain 3 Dec 2026, block 137,178,146)

- Agent ID `sun3o` (tokenId `0xecf795e92b58da971a7be9f619ece81093e6b789b4f3b96208ecf0a318c7c46b`)
  is owned by holder wallet `0x140751a4eaed820524e71eae95b5a8be99bb135f`.
- That wallet registered the `sun3o` profile in this contract on
  **29 Nov 2026 22:29:57 WIB** (`registeredAt` 1795966197, `getProfile` returns `"sun3o"`).
- `totalProfiles() = 1`, `totalAttestations() = 0` (3 Dec 2026).
- **Honest status:** the Innovation Award requires at least 30 Agent ID holder
  addresses interacting with the contract during the Submission Period. That
  gate is **not yet met** (1 profile, 0 attestations). Outreach to other holders
  is in progress.

## Functions

- `registerProfile(handle)` — create a profile bound to your Agent ID.
- `attest(subject, tag, evidenceURI)` — attest another registered holder.
- `revokeAttestation(id)` — revoke your own attestation (content is immutable).
- Views: `reputation(agent)`, `getProfile(agent)`, `isRegistered(agent)`,
  `getAttestationsBySubject(agent)`, `getAttestationsByAttester(agent)`,
  `totalProfiles()`, `totalAttestations()`.

## Run it

```bash
forge build   # Solidity 0.8.24, Foundry; forge-std is vendored under lib/
forge test    # 23 tests
```

```bash
# Testnet (deploys MockAgentID + AgentPass — needs tBNB from the faucet)
forge script script/Deploy.s.sol --rpc-url bsc_testnet --broadcast

# Mainnet (uses the OFFICIAL registry — only with explicit go-ahead)
forge script script/Deploy.s.sol --rpc-url bsc_mainnet --broadcast
```

`src/MockAgentID.sol` is a testnet-only mock of the Agent ID registry. It is
never deployed to mainnet and its `mint` exists for testing only.

## Frontend

`frontend/` is a single static page (plain HTML/CSS/JS + ethers.js v6, no build
step) deployed at https://agentpass-ipan12.vercel.app/ — connect a wallet,
register your profile, attest other holders, or look up any profile.
`frontend/index.template.html` is the source; `frontend/index.html` is the
built output with the ABI inlined (`frontend/abi.json`).

## Hackathon compliance

The design follows all 10 red lines of the Binance Agent ID Hackathon
(see `docs/SPEC.md` §7): no QR login, no tx-confirmation bypass, no transfers
without consent, open-source contract with no owner permissions, no Binance/BNB
brand impersonation, no seed/key collection, no return promises, no trading
features, Agent ID is not used as a wallet-lookup tool, no volume/account
manipulation — the 30 holders must come organically.

## Docs

- `docs/SPEC.md` — full contract spec + red-line compliance checklist.
- `docs/RESEARCH.md` — hackathon rules, award categories, scoring, submit portal.
- `docs/CONCEPT.md` — product concept and strategy.
- `docs/DEPLOY-20261129.md` — deploy log (mainnet deploy + on-chain verification).
- `docs/FRONTEND-20261129.md` — frontend build log + phone test guide.
- `docs/OUTREACH-KIT.md` — outreach plan for the 30-holder gate.

## Submission

Binance Agent ID Hackathon — submit via the official "Submit Project Now"
portal, deadline **9 Dec 2026 15:00 WIB** (08:00 UTC).

## License

MIT — see `LICENSE`.
