# Putting Shivashankara HMS online — step by step (no coding experience needed)

You will rent a small Linux server, point your domain at it, copy the project there, and run **one command**.
The server then runs four things for you: the database, the HMS, the website, and HTTPS (the padlock).

When you finish you will have:

| Address | What |
|---|---|
| `https://yourdomain.in` | Public website (booking works) and patient portal at `/portal` |
| `https://hms.yourdomain.in` | Staff HMS: reception, doctors, lab, pharmacy, admin |
| `https://hms.yourdomain.in/display` | Waiting-room TV screen |

Time needed: about 1–2 hours the first time.

---

## Step 0 — Try it on your own computer first (optional, recommended)

1. Install **Docker Desktop** from docker.com (Windows needs "WSL 2", which the installer offers to set up).
2. Unzip the project, open a terminal **in the project folder**
   (Windows: open the folder, click the address bar, type `powershell`, press Enter).
3. Run:
   ```
   docker compose up -d --build
   ```
4. Wait 3–5 minutes the first time, then open http://localhost:4000 and pick an account on the login page.
5. To stop: `docker compose down`

If that works, the online version will work too.

---

## Step 1 — Rent a server

Any provider works. Pick an **India region (Mumbai or Bangalore)** so it is fast for your patients and data stays in India.
Examples: DigitalOcean (Bangalore), AWS Lightsail (Mumbai), Hetzner, Hostinger VPS, E2E Networks.

Choose:
* **Ubuntu 24.04 LTS**
* **4 GB RAM, 2 CPUs, 80 GB disk** (2 GB RAM works for testing)
* Login with a password or SSH key — write the password down somewhere safe

Note the server's **IP address** (looks like `139.59.12.34`).

## Step 2 — Point your domain at the server

In the website where you bought your domain (GoDaddy, Hostinger, BigRock…), open **DNS settings** and add three **A records**,
each with the value = your server IP:

| Type | Name / Host | Value |
|---|---|---|
| A | `@` | your server IP |
| A | `www` | your server IP |
| A | `hms` | your server IP |

It can take from 5 minutes to a few hours to work. Check at https://dnschecker.org with `hms.yourdomain.in`.

## Step 3 — Connect to the server

On your computer open a terminal (Windows: PowerShell; Mac: Terminal) and type (use your IP):
```
ssh root@139.59.12.34
```
Type `yes` the first time, then the password (nothing shows while typing — that is normal).
You are now typing commands **on the server**. (Many providers also have a "Console" button in their website that does the same.)

## Step 4 — Install Docker on the server (one time)

Copy-paste these lines one by one:
```
apt update && apt -y upgrade
curl -fsSL https://get.docker.com | sh
apt -y install unzip
ufw allow 22 && ufw allow 80 && ufw allow 443 && ufw --force enable
```

## Step 5 — Copy the project to the server

Open a **second** terminal on **your computer** (not the server), go to the folder that has the zip, and run:
```
scp Shivashankara-Hospital-HMS.zip root@139.59.12.34:/root/
```
Back in the **server** terminal:
```
cd /root
unzip Shivashankara-Hospital-HMS.zip
cd shivashankara
```
(If you use GitHub, `git clone` your repository instead.)

## Step 6 — Fill in your settings

```
cp deploy/.env.example .env
nano .env
```
Change:
* `SITE_DOMAIN` → your domain, e.g. `shivashankarahospital.in`
* `HMS_DOMAIN` → `hms.` + your domain
* `DB_PASSWORD` and `JWT_SECRET` → long random letters and numbers (no symbols). You can make one with `openssl rand -hex 24`
* `SAMPLE_DATA=1` to test with the 50 sample patients first, or `0` for a clean hospital

Save in nano: **Ctrl+O**, **Enter**, then **Ctrl+X**.

Also put the hospital's phone numbers and address into the website:
```
nano website/index.html
```
Press **Ctrl+W**, type `SSH_CONFIG`, Enter — change `PHONE`, `EMERGENCY_PHONE`, `WHATSAPP`, `ADDRESS_EN`, `ADDRESS_TE`, `OPD_HOURS_EN`, `OPD_HOURS_TE`. Leave `HMS_API_URL` empty. Save the same way.

## Step 7 — Start everything

```
docker compose -f docker-compose.prod.yml up -d --build
```
The first build takes 5–10 minutes. Check that all parts are running:
```
docker compose -f docker-compose.prod.yml ps
```
You should see `db`, `hms` and `caddy` as **running**. Now open:
* `https://yourdomain.in` — the website
* `https://hms.yourdomain.in` — the HMS login

If the padlock/HTTPS is not ready yet, your DNS from Step 2 is probably still spreading — wait and refresh.

## Step 8 — Make it safe before real patients

1. **Change every password.** Log in as Admin (`9000000001` / `Shiva@123`) → Admin & reports → Staff → edit each person → new password.
   Turn off the demo staff you don't need (untick **Account active**) and add your real staff with **Add staff**.
2. **Switch from sample data to real data** (this deletes the sample hospital):
   ```
   nano .env                     # set SAMPLE_DATA=0
   docker compose -f docker-compose.prod.yml down -v
   docker compose -f docker-compose.prod.yml up -d --build
   ```
   ⚠️ `down -v` **erases the database**. Never run it once real patients are entered.
3. **Turn on nightly backups:**
   ```
   (crontab -l 2>/dev/null; echo "30 2 * * * /root/shivashankara/deploy/backup.sh") | crontab -
   ```
   Backups go to `/root/shivashankara/backups`. Copy them off the server now and then (e.g. with `scp` to your computer), or
   turn on the provider's automatic server backups too.
4. Set fees, test prices and procedure packages in **Admin & reports**.
5. WhatsApp: when your Meta WhatsApp Business account is approved, create the templates in `docs/WHATSAPP_TEMPLATES.md`,
   put `WHATSAPP_TOKEN` and `WHATSAPP_PHONE_ID` into `.env`, and run the Step 7 command again.
   Until then the patient-portal login code is shown on screen only while `SAMPLE_DATA=1`.

## Everyday commands (run inside `/root/shivashankara`)

| Task | Command |
|---|---|
| See if it is running | `docker compose -f docker-compose.prod.yml ps` |
| See errors / logs | `docker compose -f docker-compose.prod.yml logs -f hms` (Ctrl+C to exit) |
| Restart | `docker compose -f docker-compose.prod.yml restart` |
| Install a new version of the code | upload & unzip the new version over the old folder (keep `.env`), then the Step 7 command |
| Restore a backup | `docker compose -f docker-compose.prod.yml exec -T db pg_restore -U postgres -d ssh_hms --clean < backups/FILE.dump` |

The server restarts everything by itself after a reboot.

## Common problems

| You see | Fix |
|---|---|
| Browser says "not secure" / no padlock | DNS not ready yet, or the A records point to the wrong IP. Check dnschecker.org, wait, then `docker compose -f docker-compose.prod.yml restart caddy` |
| `Set DB_PASSWORD in .env` | You skipped Step 6, or `.env` is not in the `shivashankara` folder |
| Site does not open at all | Step 4 firewall line not run, or the provider's own firewall blocks ports 80/443 — allow them in the provider dashboard |
| Build stops with "killed" | Server has too little memory — resize to 4 GB RAM |
| Booking on the website says "please call" | The `hms` part is not running — check `ps` and `logs` |

## A note on patient data
This system stores health records, which are sensitive personal data under India's DPDP Act. Keep the server updated
(`apt update && apt -y upgrade` monthly), give each staff member their own login, keep backups, and take advice from
someone familiar with healthcare data rules before going fully live.
