# Drag Spend iOS

Ứng dụng quản lý thu chi cá nhân trên iOS, được clone từ [drag_spend_web](../drag_spend_web) và phát triển bằng **SwiftUI**.

## Tính năng

- **Đăng nhập / Đăng ký** qua Supabase Auth (email + password)
- **Thẻ chi tiêu** — tạo template gọi nhanh với nhiều mức giá (variants)
- **Kéo & thả** — kéo thẻ từ panel dưới lên vùng ngày để tạo giao dịch tức thì
- **Nhấn nhanh (+)** — thêm vào ngày đang chọn chỉ 1 chạm
- **Xem ngày** — xem + sửa/xóa giao dịch trong ngày, điều hướng prev/next
- **Sao chép từ hôm qua** — copy tất cả giao dịch của ngày trước
- **Lịch tháng** — tổng quan tháng với dots màu (đỏ=chi / xanh=thu)
- **Báo cáo** — biểu đồ cột theo ngày + breakdown danh mục
- **Danh mục mặc định** — tự động seed khi đăng ký lần đầu

## Tech Stack

| Layer       | Công nghệ                                           |
| ----------- | --------------------------------------------------- |
| UI          | SwiftUI                                             |
| Backend     | Supabase (PostgreSQL + Auth)                        |
| Charts      | Swift Charts (iOS 16+)                              |
| Drag & Drop | SwiftUI `.draggable` / `.dropDestination` (iOS 16+) |
| State       | `@ObservableObject` + `@EnvironmentObject`          |

## Yêu cầu

- iOS 16.0+
- Xcode 15+
- Tài khoản Supabase

## Cài đặt

### 1. Tạo Xcode Project

1. Mở Xcode → **File → New → Project**
2. Chọn **App** (iOS)
3. **Product Name**: `DragSpend`
4. **Interface**: SwiftUI | **Language**: Swift
5. Lưu vào thư mục `drag_spend_ios/`

### 2. Thêm source files

Copy toàn bộ thư mục `DragSpend/` trong repo này vào Xcode project:

- Xóa file `ContentView.swift` mặc định
- Kéo thả từng thư mục (`Models/`, `Store/`, `Services/`, `Utils/`, `Views/`) vào Xcode navigator
- Chọn **"Create groups"** và check **"Copy items if needed"**

### 3. Thêm Swift Package Dependencies

**File → Add Package Dependencies...**

| Package        | URL                                                    | Version    |
| -------------- | ------------------------------------------------------ | ---------- |
| supabase-swift | `https://github.com/supabase-community/supabase-swift` | `>= 2.0.0` |

Chọn product: **Supabase**

### 4. Cấu hình Supabase credentials

Mở `DragSpend/Config.swift` và điền thông tin:

```swift
enum Config {
    static let supabaseURL = "https://YOUR_PROJECT_ID.supabase.co"
    static let supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY"
}
```

Lấy thông tin từ: **Supabase Dashboard → Project Settings → API**

### 5. Thiết lập Supabase Database

Chạy các migration SQL trong thư mục `../drag_spend_web/supabase/`:

```sql
-- Supabase Dashboard → SQL Editor
-- Chạy theo thứ tự:
1. schema.sql
2. migrations/001_update_categories.sql
3. migrations/002_seed_default_cards.sql
```

### 6. UTType Export (cho Drag & Drop)

Thêm vào `Info.plist` của Xcode project:

```xml
<key>UTExportedTypeDeclarations</key>
<array>
    <dict>
        <key>UTTypeIdentifier</key>
        <string>public.json</string>
    </dict>
</array>
```

> **Note**: Nếu build gặp lỗi về UTType, xem phần Troubleshooting bên dưới.

### 7. Build & Run

- Chọn simulator hoặc device thật (iOS 16+)
- **Cmd+R** để build và chạy

---

## Cấu trúc project

```
DragSpend/
├── DragSpendApp.swift          # App entry point, auth listener
├── Config.swift                # Supabase credentials (THAY ĐỔI ĐÂY)
│
├── Models/
│   └── Models.swift            # Profile, Category, SpendingCard, Transaction, Payloads
│
├── Store/
│   └── AppStore.swift          # State management + tất cả API calls
│
├── Services/
│   └── SupabaseManager.swift   # Supabase client singleton
│
├── Utils/
│   ├── Currency.swift          # formatCompact, parseCompact, formatVND
│   ├── DateUtils.swift         # date helpers (Vietnamese locale)
│   └── Extensions.swift        # Color(hex:), .cardStyle(), .appIndigo, ...
│
└── Views/
    ├── Auth/
    │   ├── LoginView.swift
    │   └── RegisterView.swift
    │
    └── Dashboard/
        ├── DashboardView.swift         # Main container + bottom tab bar
        ├── DashboardHeader.swift       # App bar với logo + logout
        ├── DayWithCardsView.swift      # Split: day (top) + cards (bottom)
        ├── SelectedDayView.swift       # Drop zone + transaction list
        ├── TransactionRow.swift        # Swipe-to-delete, context menu
        ├── CardPanelView.swift         # Horizontal scrollable card panel
        ├── SpendingCardRow.swift       # Card item với drag + quick-add
        ├── MonthlyCalendarView.swift   # Calendar grid + monthly stats
        ├── ReportView.swift            # Bar chart + category breakdown
        ├── CreateCardSheet.swift       # Create/edit card + variants
        └── EditTransactionSheet.swift  # Edit transaction
```

## Luồng Kéo & Thả (Drag & Drop)

```
[Card Panel - bottom]
  └─ Long press card → bắt đầu drag
      └─ Kéo lên vùng ngày (top)
          └─ .dropDestination → gọi createTransaction()
              └─ Transaction xuất hiện ngay lập tức
```

**Cách dùng:**

1. Mở tab **"Hôm nay"** (đây là DayWithCardsView)
2. Phần dưới hiện danh sách thẻ
3. **Long press** một thẻ → kéo lên phần trên (vùng ngày)
4. Thả để tạo giao dịch tức thì
5. **Hoặc**: Nhấn nút **"Thêm"** dưới mỗi thẻ

## Troubleshooting

### Lỗi "Cannot find type 'AnyJSON'"

Đảm bảo đã import đúng product từ `supabase-swift`: chọn **Supabase** (không phải PostgREST riêng lẻ).

### Lỗi decode Supabase

Kiểm tra model properties dùng camelCase khớp với snake_case trong DB. SDK tự động chuyển đổi.

### Drag & Drop không hoạt động trên Simulator

Drag & Drop hoạt động tốt nhất trên device thật. Trên simulator, thử dùng chuột click giữ và kéo.

### Charts không hiển thị

Đảm bảo deployment target >= iOS 16.0 (Swift Charts yêu cầu iOS 16+).
