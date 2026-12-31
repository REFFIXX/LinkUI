<p align="center">
  <img src="media/banner.svg" width="100%" alt="LinkUI. Monokai frontend, live traffic, terminal, and touch.">
</p>

<p align="center">
  <b>One smooth UI for the router you already have.</b><br>
  No account. No cloud. Just your router, finally nice to use.
</p>

<p align="center">
  <a href="https://github.com/REFFIXX/LinkUI/releases"><img src="https://img.shields.io/badge/release-1.0.6-ffd866?style=flat-square&labelColor=0b1013" alt="Release 1.0.6"></a>
  <img src="https://img.shields.io/badge/for-OpenWrt-66d9ef?style=flat-square&labelColor=0b1013" alt="For OpenWrt">
  <img src="https://img.shields.io/badge/brand-any-a6e22e?style=flat-square&labelColor=0b1013" alt="Any brand of router">
  <img src="https://img.shields.io/badge/account-none-ff6188?style=flat-square&labelColor=0b1013" alt="No account">
</p>

<p align="center">
  <a href="https://reffix.dk/demo"><img src="media/try-it-now.svg" width="560" alt="▶ TRY IT NOW: the live demo at reffix.dk/demo"></a>
</p>

<p align="center">
  <a href="#routers">Routers</a> · <a href="#install">Install</a> · <a href="#what-it-brings">What it brings</a> · <a href="#from-milk-to-link">From Milk to Link</a>
</p>

**LinkUI** is one web UI for every router that runs OpenWrt 25.12 or newer, whatever the brand. You install it, and flash nothing. It is the new name for **MilkUI**.

<p align="center"><a href="https://reffix.dk/demo"><img src="media/traffic.png" width="100%" alt="Live Traffic: connections on a globe, and every device with its speed"></a></p>

<table>
  <tr>
    <td width="33%"><a href="media/home.png"><img src="media/home.png" alt="Home: ping, internet, Wi-Fi, and devices"></a></td>
    <td width="33%"><a href="media/wifi.png"><img src="media/wifi.png" alt="Networks and Radios: each band with its speed, devices, and a code to join"></a></td>
    <td width="33%"><a href="media/vlans.png"><img src="media/vlans.png" alt="VLANs and Ports: a map of the sockets on the router"></a></td>
  </tr>
</table>

<a id="routers"></a>

<h2><img src="https://img.shields.io/badge/%E2%97%8F-ff6188?style=flat-square" alt=""> Supported routers</h2>

**Any brand, any model**, as long as it has:

| | |
|---|---|
| **Firmware** | OpenWrt 25.12 or newer |
| **Memory** | 128 MB or more |
| **Free room** | about 3 MB, and about 120 MB more with every extra |
| **Not** | an old `swconfig` switch. The installer looks, and says so |

It is a package next to LuCI, or in its place.

LinkUI looks at what your router really has, and shows only the pages that fit it. A router without Wi-Fi gets no Wi-Fi pages.

The firmware that came with your router does not fit, unless it is OpenWrt 25.12 or newer.

**Want a whole firmware with LinkUI in it?** That is **[LinkWRT](https://github.com/REFFIXX/LinkWRT)**, for the Flint 4, Flint 2, Beryl AX, Beryl 7, and Brume 2.

<a id="install"></a>

<h2><img src="https://img.shields.io/badge/%E2%97%8F-fc9867?style=flat-square" alt=""> Install</h2>

Make a backup first (LuCI: **System → Backup**). Then log in with SSH and run this line:

```sh
sh -c "$(wget -qO- https://raw.githubusercontent.com/REFFIXX/LinkUI/apk/install.sh)"
```

It looks at your router first. When it does not fit, it says why and changes nothing. Then it asks two things:

<p align="center"><img src="media/installer.png" width="760" alt="The installer of LinkUI in a terminal: it shows the router, and asks how you want it and which extras to add"></p>

1. **In the place of LuCI, or next to it?** In its place, LuCI stays one click away.
2. **The extras too?** Take everything, pick from the list, or only LinkUI. Everything is the complete LinkUI: AdGuard Home, Encrypted DNS, banIP, Smart Queue, Multi-WAN, WireGuard, Tailscale, Dynamic DNS, UPnP, data usage, speed limits, and iPhone over USB, as far as your router has room.

> **All extras stay off.** Your internet and DNS work as before. Open the page of each one that you want in LinkUI, and turn it on there. What you left out has an **Install** button on its page.

**Update or remove it** later on **System → Upgrade**, or over SSH with `linkui update` and `linkui remove`. Your settings and OpenWrt stay.

<a id="what-it-brings"></a>

<h2><img src="https://img.shields.io/badge/%E2%97%8F-a6e22e?style=flat-square" alt=""> What it brings</h2>

<table>
  <tr>
    <td width="50%" valign="top">
      <p><b>🔗 Install it, don't flash it</b><br>
      Your firmware stays, and so do your Wi-Fi names, passwords, and internet settings.</p>
    </td>
    <td width="50%" valign="top">
      <p><b>🧠 It knows your router</b><br>
      It looks at the radios, ports, and extras your router really has, and shows only the pages that fit. Live pictures show what a change will do <b>before you save it</b>.</p>
    </td>
  </tr>
  <tr>
    <td valign="top">
      <p><b>🛟 You can't lock yourself out</b><br>
      A change that cuts you off goes back by itself.</p>
    </td>
    <td valign="top">
      <p><b>📶 Wi-Fi that makes sense</b><br>
      Names, guests, and gadgets with simple switches. The deep settings are one click further in.</p>
    </td>
  </tr>
  <tr>
    <td valign="top">
      <p><b>🌍 See your network live</b><br>
      Who is online, what they use, and where in the world it goes, on a globe or a flat map. The data stays on your router.</p>
    </td>
    <td valign="top">
      <p><b>🔒 Privacy without a manual</b><br>
      VPN, ad blocking, and secure DNS, from pages a human can read. The firewall log shows who knocks, and from which country.</p>
    </td>
  </tr>
  <tr>
    <td valign="top">
      <p><b>⌨️ A terminal in the page</b><br>
      A real command line on your router, in the browser. No extra program needed.</p>
    </td>
    <td valign="top">
      <p><b>✨ Smooth everywhere</b><br>
      Dark and light, soft motion, and pages that work as well under a thumb as on a big screen.</p>
    </td>
  </tr>
</table>

<a id="from-milk-to-link"></a>

<h2><img src="https://img.shields.io/badge/%E2%97%8F-ab9df2?style=flat-square" alt=""> From Milk to Link</h2>

**You have MilkUI?** Open **System → Upgrade** and press the button. Your settings and your theme stay, and from then on your router gets its updates from here.

The look is more professional. The idea is the same as on day one: **a router should be easy, but professional.** And if you love the milk, **Monokai milk** is still there under the themes. 🥛

Commands, folders, and settings on a router are still called `milkui`, so that nothing breaks for people who use it today.

LinkUI is not made by, or connected to, OpenWrt.
