# App Store Connect API 速查

所有示例都用 `asc-api auto ...`。不在项目目录时把 `auto` 换成 profile 名。
基础地址：`https://api.appstoreconnect.apple.com`。资源都是 JSON:API 格式：`data`、`attributes`、`relationships`、`included`、`links.next`。
权威文档：https://developer.apple.com/documentation/appstoreconnectapi

## 目录
1. App 与 ID 查找
2. 构建与 TestFlight
3. 版本与元数据
4. 提交审核（流程）
5. 用户评论
6. 销售与财务报告
7. 通用技巧

## 1. App 与 ID 查找

```bash
# 所有 App
asc-api auto GET '/v1/apps?fields[apps]=name,bundleId,sku&limit=200'
# 按 bundle ID 找 App id
APP_ID=$(asc-api auto GET '/v1/apps?filter[bundleId]=com.example.app&fields[apps]=name' | jq -r '.data[0].id')
```

## 2. 构建与 TestFlight

```bash
# 最近的构建
asc-api auto GET "/v1/builds?filter[app]=$APP_ID&sort=-uploadedDate&limit=5&fields[builds]=version,uploadedDate,processingState,expired"
# 按版本号（CFBundleVersion）找构建
asc-api auto GET "/v1/builds?filter[app]=$APP_ID&filter[version]=123"
# 构建对应的营销版本号（CFBundleShortVersionString）
asc-api auto GET "/v1/builds/$BUILD_ID/preReleaseVersion"

# 测试组
asc-api auto GET "/v1/betaGroups?filter[app]=$APP_ID&fields[betaGroups]=name,isInternalGroup,publicLinkEnabled"
# 把构建加入测试组
asc-api auto POST "/v1/betaGroups/$GROUP_ID/relationships/builds" \
  -d '{"data":[{"type":"builds","id":"'"$BUILD_ID"'"}]}'

# 测试员
asc-api auto GET "/v1/betaTesters?filter[betaGroups]=$GROUP_ID&limit=200"

# 设置「测试内容」（What to Test）
asc-api auto GET "/v1/builds/$BUILD_ID/betaBuildLocalizations"
asc-api auto PATCH "/v1/betaBuildLocalizations/$LOC_ID" \
  -d '{"data":{"type":"betaBuildLocalizations","id":"'"$LOC_ID"'","attributes":{"whatsNew":"修复若干问题"}}}'

# 外部测试需要提交 Beta 审核（对外可见，先确认）
asc-api auto POST /v1/betaAppReviewSubmissions \
  -d '{"data":{"type":"betaAppReviewSubmissions","relationships":{"build":{"data":{"type":"builds","id":"'"$BUILD_ID"'"}}}}}'
```

`processingState` 为 `VALID` 后，构建才能用于测试或提交审核。

## 3. 版本与元数据

```bash
# App Store 版本（platform: IOS / MAC_OS / TV_OS / VISION_OS）
asc-api auto GET "/v1/apps/$APP_ID/appStoreVersions?filter[platform]=IOS&limit=5&fields[appStoreVersions]=versionString,appStoreState,releaseType,createdDate"

# 新建版本
asc-api auto POST /v1/appStoreVersions -d '{"data":{"type":"appStoreVersions",
  "attributes":{"platform":"IOS","versionString":"1.2.0"},
  "relationships":{"app":{"data":{"type":"apps","id":"'"$APP_ID"'"}}}}}'

# 给版本选择构建
asc-api auto PATCH "/v1/appStoreVersions/$VERSION_ID/relationships/build" \
  -d '{"data":{"type":"builds","id":"'"$BUILD_ID"'"}}'

# 各语言的更新说明、描述、关键词
asc-api auto GET "/v1/appStoreVersions/$VERSION_ID/appStoreVersionLocalizations?fields[appStoreVersionLocalizations]=locale,whatsNew"
asc-api auto PATCH "/v1/appStoreVersionLocalizations/$LOC_ID" \
  -d '{"data":{"type":"appStoreVersionLocalizations","id":"'"$LOC_ID"'","attributes":{"whatsNew":"..."}}}'
```

App 名称、副标题等在 `appInfos` → `appInfoLocalizations` 下：`/v1/apps/$APP_ID/appInfos`。

## 4. 提交审核（流程）

提交审核对外可见，执行前先向用户确认。确认内容包括：组织、App、版本号、构建号。

1. 确认版本已选好构建，元数据和截图都齐全。
2. 创建审核提交：
   ```bash
   SUB_ID=$(asc-api auto POST /v1/reviewSubmissions -d '{"data":{"type":"reviewSubmissions",
     "attributes":{"platform":"IOS"},
     "relationships":{"app":{"data":{"type":"apps","id":"'"$APP_ID"'"}}}}}' | jq -r '.data.id')
   ```
3. 把版本加进去：
   ```bash
   asc-api auto POST /v1/reviewSubmissionItems -d '{"data":{"type":"reviewSubmissionItems",
     "relationships":{"reviewSubmission":{"data":{"type":"reviewSubmissions","id":"'"$SUB_ID"'"}},
                      "appStoreVersion":{"data":{"type":"appStoreVersions","id":"'"$VERSION_ID"'"}}}}}'
   ```
4. 正式提交：
   ```bash
   asc-api auto PATCH "/v1/reviewSubmissions/$SUB_ID" \
     -d '{"data":{"type":"reviewSubmissions","id":"'"$SUB_ID"'","attributes":{"submitted":true}}}'
   ```

如果某一步返回 409，看 `errors[].detail`，通常是缺元数据、截图或出口合规信息。

## 5. 用户评论

```bash
asc-api auto GET "/v1/apps/$APP_ID/customerReviews?sort=-createdDate&limit=20&fields[customerReviews]=rating,title,body,territory,createdDate" \
  | jq -r '.data[].attributes | "\(.rating)★ [\(.territory)] \(.title) — \(.body)"'
# 回复评论（对外可见，先确认）
asc-api auto POST /v1/customerReviewResponses -d '{"data":{"type":"customerReviewResponses",
  "attributes":{"responseBody":"感谢反馈……"},
  "relationships":{"review":{"data":{"type":"customerReviews","id":"'"$REVIEW_ID"'"}}}}}'
```

## 6. 销售与财务报告

报告返回的是 gzip 压缩的 TSV，需要输出到文件再解压。需要 vendor number（在 App Store Connect「付款和财务报告」页面可以看到），并且 key 要有 Sales 或 Finance 相关权限。

```bash
asc-api acme GET '/v1/salesReports?filter[frequency]=DAILY&filter[reportType]=SALES&filter[reportSubType]=SUMMARY&filter[vendorNumber]=8xxxxxxx&filter[reportDate]=2026-12-01' \
  -H 'Accept: application/a-gzip' -o report.tsv.gz && gunzip -f report.tsv.gz && head report.tsv
```

## 7. 通用技巧

- **分页**：
  ```bash
  next='/v1/apps?limit=200'
  while [ -n "$next" ] && [ "$next" != null ]; do
    r=$(asc-api auto GET "$next")
    echo "$r" | jq -c '.data[]'
    next=$(echo "$r" | jq -r '.links.next // empty')
  done
  ```
- **关联资源一次取回**：`include=builds` 加上 `fields[builds]=...`，结果在 `included` 里。
- **筛选**：`filter[字段]=值`，多个值用逗号分隔。
- **排序**：`sort=-createdDate`，前面的 `-` 表示倒序。
- **错误格式**：`{"errors":[{"status":"409","code":"ENTITY_ERROR...","detail":"..."}]}`。把 `detail` 原样告诉用户。
- **限流**：响应头里有 `X-Rate-Limit`。批量操作时放慢速度；遇到 429 就退避重试。
