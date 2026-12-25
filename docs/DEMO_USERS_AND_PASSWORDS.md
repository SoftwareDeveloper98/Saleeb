# Local demo users and passwords

> **Local development/QA only.** These are shared demo credentials, not production accounts. Do not enable demo seeding on a public deployment, and change or disable these defaults before exposing a development environment.

Sign in with the **National ID** and password. The names and IDs below are synthetic seed/test data, not real user records or personal identifiers.

The accounts come from the backend demo seed (`Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/users.json` and `profiles.json`). The seed contains no plaintext passwords; credentials are supplied by backend configuration. These values match the repository local launch profiles, where `Seed__ResetPasswords=true` resets seeded credentials at startup.

| Name | National ID (login) | User type | Local demo password |
|---|---|---|---|
| مينا ماجد صبحي فهمي | `32000000000001` | Student (مخدوم) | `Demo12345` |
| مريم عادل فكري جرجس | `32000000000002` | Student (مخدوم) | `Demo12345` |
| يوسف حنا مرقس لبيب | `32000000000003` | Student (مخدوم) | `Demo12345` |
| بيتر سامي نجيب سمعان | `32000000000004` | Student (مخدوم) | `Demo12345` |
| مارينا ميلاد عزمي عازر | `32000000000005` | Student (مخدوم) | `Demo12345` |
| كيرلس إيهاب لبيب فهمي | `32000000000006` | Student (مخدوم) | `Demo12345` |
| دميانة وجيه شفيق جرجس | `32000000000007` | Student (مخدوم) | `Demo12345` |
| أندرو رأفت سعد لبيب | `32000000000008` | Student (مخدوم) | `Demo12345` |
| جورج نبيل ثابت سمعان | `32000000000009` | Student (مخدوم) | `Demo12345` |
| ماريا هاني يوسف عازر | `32000000000010` | Student (مخدوم) | `Demo12345` |
| كيرلس ميخائيل فهمي جرجس | `32000000000011` | Servant (خادم) | `Demo12345` |
| مينا رزق جرجس لبيب | `32000000000012` | Servant (خادم) | `Demo12345` |
| أحمد سمير لبيب سمعان | `32000000000013` | Secretary (أمين) | `Demo12345` |
| محمد فؤاد سمعان عازر | `32000000000014` | Assistant secretary (أمين مساعد) | `Demo12345` |
| أبونا بيشوي عازر فهمي | `32000000000015` | Demo admin (مسؤول) | `Admin@123` |
| أندرو سمير فهمي جرجس | `32000000000016` | Servant (خادم) | `Demo12345` |
| بيشوي نادر جرجس لبيب | `32000000000017` | Assistant secretary (أمين مساعد) | `Demo12345` |
| جرجس صموئيل لبيب سمعان | `32000000000018` | Assistant secretary (أمين مساعد) | `Demo12345` |
| بيتر وليم سمعان عازر | `32000000000019` | Servant (خادم) | `Demo12345` |
| مينا أسعد عازر فهمي | `32000000000020` | Assistant secretary (أمين مساعد) | `Demo12345` |
| مارك إميل فهمي جرجس | `32000000000021` | Servant (خادم) | `Demo12345` |
| أندرو عادل جرجس لبيب | `32000000000022` | Assistant secretary (أمين مساعد) | `Demo12345` |
| ديفيد ماهر لبيب سمعان | `32000000000023` | Servant (خادم) | `Demo12345` |
| فادي رمزي سمعان عازر | `32000000000024` | Assistant secretary (أمين مساعد) | `Demo12345` |
| بيشوي ثروت عازر فهمي | `32000000000025` | Servant (خادم) | `Demo12345` |
| بولا نادر فهمي جرجس | `32000000000026` | Secretary (أمين) | `Demo12345` |
| إيريني وجيه جرجس لبيب | `32000000000027` | Assistant secretary (أمين مساعد) | `Demo12345` |
| يوستينا حنا لبيب سمعان | `32000000000028` | Servant (خادم) | `Demo12345` |
| كيرلس ناجح سمعان عازر | `32000000000029` | Student (مخدوم) | `Demo12345` |
| روماني بولس عازر فهمي | `32000000000030` | Student (مخدوم) | `Demo12345` |
| سارة مجدي فهمي جرجس | `32000000000031` | Student (مخدوم) | `Demo12345` |
| Bootstrap admin (optional) | `30000000000001` (from `Seed__AdminNationalId`) | Bootstrap admin | `Admin@123` |

### Credential configuration

- Non-admin demo accounts use `Seed__DemoPassword` (local default: `Demo12345`).
- `ADM-1001` uses `Seed__DemoAdminPassword` (local default: `Admin@123`); if this setting is omitted, the backend falls back to `Seed__DemoPassword`.
- The optional bootstrap admin uses `Seed__AdminNationalId` plus `Seed__AdminPassword` (local default National ID: `30000000000001`; local default password: `Admin@123`).
- On a deployed/test environment, configured values may differ. This file documents local defaults only; backend configuration is authoritative.
- Do not copy real users’ names, National IDs, contact details, password hashes, or passwords into app documentation.
