#!/bin/bash

# 🚀 MED-Dataset Platform 快速部署脚本
# 老王出品，必属精品！一键部署到多个平台

echo "🔥 老王的一键部署神器启动！"
echo "================================="

# 检查必要依赖
command -v git >/dev/null 2>&1 || { echo "❌ 需要安装 git"; exit 1; }
command -v npm >/dev/null 2>&1 || { echo "❌ 需要安装 npm"; exit 1; }

echo "📋 请选择部署平台："
echo "1) Vercel (推荐 - 免费、快速)"
echo "2) Netlify (备选 - 稳定)"
echo "3) Railway (全栈应用)"
echo "4) 本地测试部署"

read -p "请输入选择 (1-4): " choice

case $choice in
    1)
        echo "🚀 部署到 Vercel..."

        # 检查是否安装了 Vercel CLI
        if ! command -v vercel &> /dev/null; then
            echo "📦 安装 Vercel CLI..."
            npm install -g vercel
        fi

        # 创建 vercel.json 配置
        cat > vercel.json << EOF
{
  "version": 2,
  "builds": [
    {
      "src": "package.json",
      "use": "@vercel/next"
    }
  ],
  "routes": [
    {
      "src": "/(.*)",
      "dest": "/"
    }
  ],
  "env": {
    "NODE_ENV": "production"
  },
  "functions": {
    "app/api/**/*.js": {
      "maxDuration": 30
    }
  }
}
EOF

        echo "⚙️ 优化生产环境配置..."
        # 创建环境变量配置
        cat > .env.production << EOF
NODE_ENV=production
NEXT_PUBLIC_DEMO_MODE=true
NEXT_PUBLIC_API_URL=https://your-app.vercel.app
EOF

        # 添加demo模式标识
        echo "🎯 启用演示模式..."
        npm run build

        echo "🚀 开始部署..."
        vercel --prod

        echo "✅ Vercel 部署完成！"
        echo "📱 记得在 Vercel Dashboard 设置自定义域名"
        ;;

    2)
        echo "🌐 部署到 Netlify..."

        # 创建 netlify.toml 配置
        cat > netlify.toml << EOF
[build]
  command = "npm run build"
  publish = ".next"

[build.environment]
  NODE_ENV = "production"
  NEXT_PUBLIC_DEMO_MODE = "true"

[[redirects]]
  from = "/*"
  to = "/index.html"
  status = 200

[functions]
  node_bundler = "nft"
EOF

        echo "📦 构建项目..."
        npm run build

        echo "✅ Netlify 配置完成！"
        echo "📱 请手动部署: https://app.netlify.com/drop"
        echo "或者使用 Netlify CLI: npm install -g netlify-cli && netlify deploy"
        ;;

    3)
        echo "🚂 Railway 部署配置..."

        # 创建 railway.json
        cat > railway.json << EOF
{
  "\$schema": "https://railway.app/railway.schema.json",
  "build": {
    "builder": "NIXPACKS"
  },
  "deploy": {
    "startCommand": "npm start",
    "healthcheckPath": "/",
    "healthcheckTimeout": 100,
    "restartPolicyType": "ON_FAILURE",
    "restartPolicyMaxRetries": 10
  }
}
EOF

        # 创建 Dockerfile
        cat > Dockerfile.production << EOF
FROM node:18-alpine AS base

# 安装依赖
FROM base AS deps
RUN apk add --no-cache libc6-compat
WORKDIR /app

COPY package*.json ./
RUN npm ci --only=production

# 构建应用
FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .

ENV NEXT_TELEMETRY_DISABLED 1
ENV NODE_ENV production

RUN npm run build

# 生产镜像
FROM base AS runner
WORKDIR /app

ENV NODE_ENV production
ENV NEXT_TELEMETRY_DISABLED 1

RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

COPY --from=builder /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

USER nextjs

EXPOSE 1717
ENV PORT 1717

CMD ["node", "server.js"]
EOF

        echo "✅ Railway 配置完成！"
        echo "🚀 部署命令: railway login && railway deploy"
        ;;

    4)
        echo "💻 本地测试部署..."

        # 创建本地部署脚本
        cat > start-demo.sh << EOF
#!/bin/bash
echo "🚀 启动本地演示版本..."

# 设置演示模式环境变量
export NODE_ENV=production
export NEXT_PUBLIC_DEMO_MODE=true
export NEXT_PUBLIC_DEMO_MESSAGE="这是演示版本，数据仅供展示"

# 构建项目
npm run build

# 启动服务
echo "🌐 演示地址: http://localhost:1717"
echo "🎯 演示模式已启用，适合录制演示视频"
npm start
EOF

        chmod +x start-demo.sh

        echo "✅ 本地演示配置完成！"
        echo "🚀 运行: ./start-demo.sh"
        ;;

    *)
        echo "❌ 无效选择"
        exit 1
        ;;
esac

echo ""
echo "🎉 部署配置完成！"
echo ""
echo "📋 后续步骤："
echo "1. 🔗 获取部署URL"
echo "2. 📝 更新README中的Demo链接"
echo "3. 🎬 录制功能演示视频"
echo "4. 📊 配置Google Analytics (可选)"
echo "5. 🚀 开始推广！"
echo ""
echo "💡 老王提醒：记得在GitHub仓库设置中添加Website字段！"