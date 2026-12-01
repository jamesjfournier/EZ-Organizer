# 📦 EZ Organizer

### Lightweight Inventory & Storage Organization for macOS and Windows

**Everything has a place. EZ Organizer helps you find it.**

Are you like me? Do you have drawers, organization boxes, and storage containers filled with USB cables, chargers, adapters, computer components, and miscellaneous accessories? Don't you hate having to dig through multiple boxes just to find one specific cable?

EZ Organizer was created to solve that exact problem.

Simply label your storage locations, add the items they contain, and search for whatever you need. EZ Organizer tells you where it is stored and how many you have.

Built without a traditional graphical user interface, EZ Organizer focuses on speed, simplicity, optimization, and minimal system overhead.

![Version](https://img.shields.io/badge/Version-1.2-blue?style=flat-square)
![macOS](https://img.shields.io/badge/macOS-11.0%2B-000000?style=flat-square&logo=apple&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-x64-0078D6?style=flat-square&logo=windows&logoColor=white)
![Ruby](https://img.shields.io/badge/Language-Ruby-CC342D?style=flat-square&logo=ruby&logoColor=white)
![SQLite](https://img.shields.io/badge/Database-SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white)
![Network](https://img.shields.io/badge/Network-Shared%20Database-brightgreen?style=flat-square)

### ⬇️ Download

[![Download EZ Organizer](https://img.shields.io/badge/Download-EZ%20Organizer%201.2-blue?style=for-the-badge&logo=github)](https://github.com/jamesjfournier/EZ-Organizer/releases/tag/v1.2)

Available for macOS and 64-bit Windows.

---

## 🖥️ Application Overview

![EZ Organizer Main Application Interface](assets/app-main-view.png)

EZ Organizer uses a lightweight, interactive text-based interface with six main menu options:

1. Search
2. Create location
3. Add items to a location
4. Remove or move items
5. Remove or edit locations
6. Settings

No complicated organizational hierarchy. No unnecessary graphical elements. Just a simple, searchable inventory of your belongings.

**Know what you have. Know where it is. Find it in seconds.**

---

## ✨ Features

### 📦 Storage Location Management

- Create and label storage locations.
- Organize boxes, drawers, shelves, cabinets, and other storage spaces.
- Edit or remove existing locations.
- Automatically identify storage types and colors from location names.

### 🏷️ Item Management

- Add items directly to storage locations.
- Track item quantities.
- Move items between locations.
- Remove items from your inventory.
- Automatically increase quantities when adding existing items to the same location.

### 🔍 Quick Search

- Quickly search your entire inventory.
- Identify where an item is stored.
- View available quantities.
- Find items stored in multiple locations.

### 🌐 Network Database Sharing

- Share a single database across multiple computers.
- Access and update the same inventory over your local network.
- Avoid maintaining duplicate inventories.
- Switch between local and shared databases.

### ⚡ Lightweight & Optimized

- Fast, text-based interface.
- Minimal application overhead.
- Lightweight SQLite database.
- No additional Ruby package dependencies.
- No cloud service required for inventory management.
- Adjustable text size on macOS.
- Built-in GitHub update checking.

---

## 📸 Application Walkthrough

### 📦 Storage Locations

Create and manage labeled storage locations for your belongings.

![Storage Locations](assets/storage-locations.png)

### 🏷️ Adding Items

Select a storage location and catalog the items and quantities it contains.

<table>
  <tr>
    <td width="33%" align="center">
      <b>Step 1</b>
      <br><br>
      <img src="assets/add-item-1.png" alt="Adding Items Step 1" width="100%">
    </td>
    <td width="33%" align="center">
      <b>Step 2</b>
      <br><br>
      <img src="assets/add-item-2.png" alt="Adding Items Step 2" width="100%">
    </td>
    <td width="33%" align="center">
      <b>Step 3</b>
      <br><br>
      <img src="assets/add-item-3.png" alt="Adding Items Step 3" width="100%">
    </td>
  </tr>
</table>

### 🔍 Searching for Items

Search your inventory to quickly identify where an item is stored and how many you have.

<table>
  <tr>
    <td width="50%" align="center">
      <b>Step 1</b>
      <br><br>
      <img src="assets/item-search-1.png" alt="Searching for Items Step 1" width="100%">
    </td>
    <td width="50%" align="center">
      <b>Step 2</b>
      <br><br>
      <img src="assets/item-search-2.png" alt="Searching for Items Step 2" width="100%">
    </td>
  </tr>
</table>

---

## 💡 How It Works

### 01. Create Your Locations

Label your physical storage spaces and create corresponding locations inside EZ Organizer.

For example:

- Box 1
- Box 2
- Top Drawer
- Bottom Drawer
- Shelf 1

### 02. Add Your Items

Catalog the items and quantities contained within each location.

```text
Box 1
├── HDMI Cable          x5
├── DisplayPort Cable   x3
└── USB-C Cable         x8

Box 2
├── Apple Charger       x2
├── Laptop Charger      x3
└── USB Power Adapter   x4

Top Drawer
├── Wireless Mouse      x2
├── USB Flash Drive     x4
└── Spare SSD           x1
```

### 03. Search & Find

Need an HDMI cable? Select **Search** and enter the item name.

Example search result:

| Item | Location | Quantity |
|---|---|---|
| HDMI Cable | Box 1 | 5 |

You now know exactly where your HDMI cables are stored and how many you have.

**Create a location. Add your items. Find them whenever you need them.**

---

## 🌐 Shared Network Database

EZ Organizer allows multiple computers on the same local network to access a single shared inventory database.

```text
     MacBook                 Windows PC
        │                         │
        └───────────┬─────────────┘
                    │
              Local Network
               TCP Port 8787
                    │
          ┌─────────────────────┐
          │  EZ Organizer Host  │
          │                     │
          │    organizer.db     │
          │   SQLite Database   │
          └─────────────────────┘
```

### Setting Up Database Sharing

1. Open EZ Organizer on the host computer.
2. Navigate to **Settings** and enable sharing.
3. Note the displayed host address and passphrase.
4. Open EZ Organizer on another computer.
5. Connect using the host address and passphrase.

Both computers can now read and write to the same live database.

The host application must remain open while sharing. If the host is unavailable when a client starts, the client falls back to its local database.

Local and shared databases remain separate. Automatic merging of offline changes is not documented.

Database sharing uses a direct network connection over TCP port `8787`, rather than a shared folder.

**One database. Multiple computers. One organized inventory.**

---

## ⌨️ Keyboard Controls

| Key | Action |
|---|---|
| `1` through `6` | Select a menu option |
| `Esc` | Cancel and return to the home screen |
| `Enter` on an empty prompt | Return to the previous step |
| `q` | Quit the application |
| `u` | Check for updates |

### macOS Window Controls

| Shortcut | Action |
|---|---|
| `Cmd` or `Ctrl` + `+` | Increase text and window size |
| `Cmd` or `Ctrl` + `-` | Decrease text and window size |
| `Cmd` or `Ctrl` + `0` | Restore default size |

---

## 🛠️ Technical Specifications

| Component | Specification |
|---|---|
| Application | EZ Organizer |
| Version | 1.2 |
| Platforms | macOS and Windows |
| Programming Language | Ruby |
| macOS Wrapper | Objective-C / AppKit |
| User Interface | Interactive text-based interface |
| Database | SQLite |
| Ruby Dependencies | Standard library only |
| macOS Architecture | Universal (Intel & Apple Silicon) |
| Windows Architecture | x64 |
| Windows Ruby Version | 3.4.13 |
| Windows SQLite Version | 3.54.1 |
| Network Support | Local Area Network (LAN) |
| Network Port | TCP 8787 |
| Update Service | GitHub Releases |

EZ Organizer is built around a single Ruby script named `ez`, which communicates with SQLite through the `sqlite3` command-line program.

The macOS version uses a lightweight native AppKit window, while the Windows version operates in a console window with bundled Ruby and SQLite runtimes.

---

## 💾 Data Storage

EZ Organizer stores its entire inventory in a single SQLite database file.

Your database remains in place when the application is reinstalled.

| Operating System | Database Location |
|---|---|
| macOS | `~/Library/Application Support/EZ Organizer/organizer.db` |
| Windows | `%APPDATA%\EZ Organizer\organizer.db` |

All inventory data is stored locally or accessed through your configured network host.

---

## 🚀 Installation & Setup

Download the latest installers from the [GitHub Releases page](https://github.com/jamesjfournier/EZ-Organizer/releases).

### 🍎 macOS

**System Requirements**

- macOS 11.0 Big Sur or newer.
- Intel or Apple Silicon processor.
- System-provided Ruby and SQLite.
- Display capable of showing a window approximately 560 × 380 points or larger.

**Installation**

1. Download `EZ Organizer 1.2.dmg`.
2. Open the disk image.
3. Install `EZ Organizer.app`.
4. Launch the application.

The application opens in its own window and displays its bins icon in the Dock.

### 🪟 Windows

**System Requirements**

- 64-bit Windows.
- Windows on ARM supported through x64 emulation.

**Installation**

1. Download `EZ Organizer 1.2 Setup.exe`.
2. Run the installer.
3. Launch EZ Organizer from the Start menu.

No separate Ruby or SQLite installation is required. Both are included in the installer.

---

## 📁 Project Structure

```text
EZ-Organizer/
│
├── assets/
│   ├── app-main-view.png
│   ├── storage-locations.png
│   ├── add-item-1.png
│   ├── add-item-2.png
│   ├── add-item-3.png
│   ├── item-search-1.png
│   └── item-search-2.png
│
├── macos/
│   └── EZOrganizer.m
│
├── windows/
│   └── launch.cmd
│
├── ez
├── package
└── README.md
```

---

## 🔨 Building From Source

Both macOS and Windows installers can be generated using the packaging script.

From the project directory, run:

```bash
./package
```

The packaging process generates:

```text
dist/
├── EZ Organizer 1.2.dmg
└── EZ Organizer 1.2 Setup.exe
```

The macOS build requires the Xcode Command Line Tools. The disk image is ad-hoc signed.

The Windows build automatically downloads its required runtime tools into `build/cache/`.

---

## 🔄 Application Updates

EZ Organizer automatically checks GitHub for newer releases on startup.

Users can download an available update, skip a version, or leave it for later.

Press `u` from the home screen to manually check for updates.

[View All Releases](https://github.com/jamesjfournier/EZ-Organizer/releases)

---

## 👨‍💻 About the Project

EZ Organizer was inspired by a simple everyday frustration: owning plenty of useful equipment but never remembering exactly where it was stored.

I wanted an application that would let me label my organization boxes, list what was inside them, and quickly find whatever I needed without digging through every container.

Not every application needs a complicated graphical interface. EZ Organizer was designed around three core principles:

- **Speed:** Find what you need quickly.
- **Simplicity:** Locations and items. Nothing unnecessarily complicated.
- **Efficiency:** Minimal overhead and lightweight architecture.

**Software should solve problems, not create complexity.**

### Development

Vibe coded by **Jimmy & Cursor AI**.

---

### 📦 Everything has a place. EZ Organizer helps you find it.

**Less searching. More doing.**

*EZ Organizer | Version 1.2*
