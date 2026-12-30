// Assemble a local comparison without fetching or storing the reference in the game.
const fs = require('node:fs')
const path = require('node:path')
const crypto = require('node:crypto')
const gallery = path.resolve(__dirname, '../../docs/screenshots/occidental')
const referenceHash = '7ed7d0bc53ab52abd16f4c7537692ab279402fc3522971c2961b290e5b98db5e'

function plate(canvas, left, right, subtitle, matched = false) {
  // The labels occupy a separate strip. Each frame remains 1920 by 1080.
  const image = canvas.createCanvas(3840, 1200)
  const ctx = image.getContext('2d')
  ctx.fillStyle = '#161c1b'
  ctx.fillRect(0, 0, 3840, 1200)
  for (const side of [0, 1]) {
    ctx.save()
    ctx.translate(side * 1920, 0)
    const accent = side ? '#adcabf' : '#eaba79'
    ctx.fillStyle = accent
    ctx.fillRect(34, 28, 7, 64)
    ctx.textAlign = 'left'
    ctx.fillStyle = '#f8f6ef'
    ctx.font = 'bold 52px "Liberation Sans", sans-serif'
    const title = matched ? (side ? 'After' : 'Before') : (side ? 'Backyard' : 'Salt Creek')
    ctx.fillText(title, 68, 78)
    const next = ctx.measureText(title).width + 106
    ctx.font = '40px "Liberation Sans", sans-serif'
    ctx.fillStyle = '#d3dbd6'
    ctx.fillText(!matched && side ? 'Greengage, Main Street' : subtitle, next, 77)
    ctx.font = '32px "Liberation Sans", sans-serif'
    ctx.fillStyle = accent
    ctx.textAlign = 'right'
    ctx.fillText(!matched && side ? 'RezAIT00   /   Unreal Engine 5.8' : 'Godot 4.7.2   /   1920 × 1080', 1880, 74)
    ctx.drawImage(side ? right : left, 0, 120)
    ctx.restore()
  }
  return image.toBuffer('image/png')
}

async function run() {
  const [ref, out, renders] = process.argv.slice(2)
  if (!ref || !out) throw Error('Usage: node street_review.cjs store_front.jpg OUTPUT [RENDER_DIRECTORY]')
  const pictures = ['street-east.png', 'street-across.png', 'afternoon-east.png', 'afternoon-across.png']
  const paths = pictures.map(file => path.join(gallery, file))
  if (renders) {
    paths[2] = path.join(renders, 'main_trial.png')
    paths[3] = path.join(renders, 'across_trial.png')
  }
  const inputs = [...paths, ref].map(name => fs.readFileSync(name))
  if (crypto.createHash('sha256').update(inputs[4]).digest('hex') !== referenceHash) {
    throw Error('Use the original Backyard store_front.jpg linked in the lab guide.')
  }
  const canvas = require('@napi-rs/canvas')
  const images = await Promise.all(inputs.map(file => canvas.loadImage(file)))
  const [oldEast, oldAcross, east, across, reference] = images
  for (const pic of images) {
    if (pic.width !== 1920 || pic.height !== 1080) throw Error('Expected 1920 × 1080 originals')
  }
  const template = fs.readFileSync(path.join(gallery, 'street-review.html'), 'utf8')
  const page = template.replace(/src="([^"]+)"/g, (tag, file) => {
    const index = pictures.indexOf(file)
    if (index >= 0) return 'src="data:image/png;base64,' + inputs[index].toString('base64') + '"'
    if (file.endsWith('/docs/pictures/store_front.jpg')) {
      return 'src="data:image/jpeg;base64,' + inputs[4].toString('base64') + '"'
    }
    return tag
  })
  fs.mkdirSync(out, {recursive: true})
  fs.writeFileSync(path.join(out, 'Salt-Creek-and-Backyard.html'), page)
  fs.writeFileSync(path.join(out, 'Main-Street-Before-After.png'), plate(canvas, oldEast, east, 'Main Street, looking east', true))
  fs.writeFileSync(path.join(out, 'Storefront-Before-After.png'), plate(canvas, oldAcross, across, 'The New Occidental', true))
  fs.writeFileSync(path.join(out, 'Main-Street-Side-by-Side.png'), plate(canvas, east, reference, 'Main Street, looking east'))
  fs.writeFileSync(path.join(out, 'Storefronts-Side-by-Side.png'), plate(canvas, across, reference, 'The New Occidental'))
}

run().catch(error => {
  console.error(error.message)
  process.exitCode = 1
})
