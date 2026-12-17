# Operations

How to run the production server. The setup is planned in [issue #2](https://github.com/Ultimate-Meylan/ultimate-meylan.github.io/issues/2), phases 4 to 6. Only the first section applies today.

The server's address and all secrets stay out of this public repository; ask a club admin for access.

## Prepare a new server

You need a fresh Debian server at Scaleway that you can reach as root with an SSH key.

1. Copy and run the script, choosing a name for the admin user:

   ```sh
   scp ops/harden.sh root@<server>:
   ssh root@<server>
   bash harden.sh <admin-user>
   ```

2. **Keep that session open.** From another terminal, check that you can log in and use sudo:

   ```sh
   ssh <admin-user>@<server> sudo true
   ```

3. Run `sudo reboot` once, to load any updated kernel.
4. In the Scaleway console, edit the server's security group: allow incoming 22, 80 and 443, and tick **Enable SMTP**. Outgoing email is blocked otherwise.

The script's header lists what it changes. It can be run again safely.

**Locked out of SSH?** Boot the server in rescue mode from the Scaleway console, mount its disk, and delete `etc/ssh/sshd_config.d/00-hardening.conf` there.

**Check the state:**

```sh
sudo ufw status
sudo fail2ban-client status sshd
sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'
```

## To be written in phase 4

Write each of these once it works, with the exact commands:

- **Deploy and roll back** a version
- **Configuration:** list of `.env` variables, without values
- **Logs and restart**
- **Back up and restore** the database and uploads
- **First admin account**
