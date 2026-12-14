// Every page on the site. Each tool page targets one thing people search for.
// Keep claims honest: only describe what the tool really does.

const howItWorks = [
  ['Choose a photo', 'Pick a photo from your phone or computer. It is processed right in your browser and never uploaded.'],
  ['Pick Cricut or laser', 'Cricut mode keeps shapes bold with no tiny pieces. Laser mode keeps finer detail for engraving.'],
  ['Fix it up', 'Use the Detail slider, Thicken lines, or the Eraser to remove anything you don’t want.'],
  ['Download the SVG', 'Set the size, download, and open it in Cricut Design Space, LightBurn or any design app.'],
];

const commonFaq = [
  ['Is it free?', 'Your first 3 downloads are free, with no sign-up. After that, unlimited downloads are $7.99 a month or $39.99 a year, and you can cancel any time.'],
  ['Are my photos uploaded anywhere?', 'No. The clean-up and tracing run inside your browser, on your own device. Your photo never leaves it.'],
  ['Does it work on my phone?', 'Yes. It works in the browser on iPhone, Android, Mac, Windows and Chromebook.'],
  ['What file do I get?', 'A clean black SVG with a real size (inches for Cricut, millimeters for laser), ready to cut or engrave.'],
];

export const site = {
  name: 'CutTrace',
  tagline: 'Photo to cut file in seconds',
};

export const pages = [
  {
    slug: '',
    title: 'Photo to SVG for Cricut & Laser | CutTrace',
    description: 'Turn any photo into a clean SVG cut file for Cricut or laser engravers, right in your browser. 3 free downloads, no sign-up.',
    h1: 'Turn any photo into a clean SVG cut file',
    lead: 'For Cricut and laser engravers. Pick a photo, tidy it up, download a ready-to-cut SVG. Your photo never leaves your device.',
    sections: [
      ['Made for crafters', 'Pet portraits, family photos, handwriting, kids’ drawings, logos. CutTrace turns them into bold black shapes with smooth edges, removes stray specks, and saves an SVG at the size you choose, so it imports straight into Cricut Design Space or LightBurn.'],
      ['Cricut or laser, tuned for each', 'Blades can’t cut tiny pieces, so Cricut mode removes them and smooths curves more. Lasers can engrave fine detail, so laser mode keeps more of it and sizes the file in millimeters.'],
    ],
  },
  {
    slug: 'pet-photo-to-svg',
    title: 'Pet Photo to SVG: Make a Dog or Cat Decal | CutTrace',
    description: 'Turn a photo of your dog or cat into an SVG for a Cricut decal, shirt or tumbler, or a laser-engraved keepsake. 3 free downloads.',
    h1: 'Turn your pet’s photo into an SVG',
    lead: 'Make a decal, shirt, tumbler or engraved keepsake of your dog or cat from a regular phone photo.',
    sections: [
      ['Tips for a great pet cut file', 'Use a well-lit photo where your pet’s face fills most of the picture and the background is plain. Start with Detail around the middle: move toward Bold for vinyl and iron-on, toward Fine for engraving. Use the Eraser to clean up the background.'],
      ['Popular pet projects', 'Car window decals, custom dog-mom shirts, tumbler wraps, memorial ornaments and engraved slate or wood signs.'],
    ],
  },
  {
    slug: 'handwriting-to-svg',
    title: 'Handwriting to SVG: Recipes, Signatures & Notes | CutTrace',
    description: 'Turn a handwritten recipe, signature or note into an SVG for Cricut or laser engraving. Keep a loved one’s handwriting forever.',
    h1: 'Turn handwriting into an SVG',
    lead: 'Keep a loved one’s handwriting forever: a recipe card on a cutting board, a signature on a mug, a note on an ornament.',
    sections: [
      ['How to photograph handwriting', 'Lay the paper flat in daylight, hold your phone straight above it, and avoid shadows. Dark ink on white paper works best. If the ink is faint, move Detail toward Fine and use Thicken to make thin lines cuttable.'],
      ['Popular handwriting projects', 'Engraved recipe cutting boards, memorial ornaments, signature tattoos stencils, mugs and tumblers, framed notes.'],
    ],
  },
  {
    slug: 'kids-drawing-to-svg',
    title: 'Kids’ Drawing to SVG for Cricut Shirts & Decals | CutTrace',
    description: 'Turn your child’s drawing into an SVG for iron-on shirts, decals and engraved gifts. Free to try in your browser.',
    h1: 'Turn your kid’s drawing into an SVG',
    lead: 'Turn their artwork into shirts, tote bags, decals and engraved gifts they’ll love.',
    sections: [
      ['Getting a clean result', 'Ask for a drawing in dark marker on white paper if you can. Crayon and pencil work too: use Thicken so thin lines don’t break, and the Eraser for smudges.'],
      ['Gift ideas', 'Grandparent shirts, Mother’s and Father’s Day mugs, engraved keepsake boxes, custom tote bags and stickers.'],
    ],
  },
  {
    slug: 'logo-to-svg',
    title: 'Convert a Logo Image to SVG for Cricut & Laser | CutTrace',
    description: 'Convert a PNG or JPG logo into a clean SVG cut file for Cricut vinyl or laser engraving. Smooth edges, no specks.',
    h1: 'Convert a logo image to SVG',
    lead: 'Got a logo only as a PNG or JPG? Turn it into a clean, smooth SVG for vinyl, shirts or engraving.',
    sections: [
      ['Best results', 'Use the largest version of the logo you have. One-color logos work best. If your logo is light on a dark background, tick Invert.'],
      ['Please note', 'Only convert logos you own or have permission to use.'],
    ],
  },
  {
    slug: 'photo-to-laser-engraving-file',
    title: 'Photo to Laser Engraving File (SVG) | CutTrace',
    description: 'Turn a photo into an SVG for laser engraving on wood, slate, leather and acrylic. Works with LightBurn, xTool and Glowforge.',
    h1: 'Turn a photo into a laser engraving file',
    lead: 'Make a clean black-and-white SVG for engraving wood, slate, leather or acrylic. Sized in millimeters.',
    sections: [
      ['Laser mode', 'Laser mode keeps finer detail than Cricut mode. Try Detail toward Fine for portraits and pets, and use Thicken if thin lines disappear on darker woods.'],
      ['Works with your software', 'The SVG imports into LightBurn, xTool Creative Space, Glowforge and most laser software. Check the size after importing.'],
    ],
  },
  {
    slug: 'image-to-svg-for-cricut',
    title: 'Image to SVG for Cricut Design Space | CutTrace',
    description: 'Convert any JPG or PNG image into a clean SVG cut file for Cricut Design Space. Bold shapes, no tiny pieces, real size in inches.',
    h1: 'Convert an image to SVG for Cricut',
    lead: 'Turn any JPG or PNG into a cut-ready SVG for Cricut Design Space, with bold shapes and no tiny pieces.',
    sections: [
      ['Why not just upload the JPG?', 'Design Space can cut a JPG, but you have to erase the background by hand and the edges are often rough. An SVG from CutTrace has smooth edges, no specks, and keeps its size.'],
      ['Cut-friendly by design', 'Cricut mode removes pieces too small to cut or weed and smooths curves, so your blade follows clean lines.'],
    ],
  },
  {
    slug: 'how-to-upload-svg-to-cricut-design-space',
    title: 'How to Upload an SVG to Cricut Design Space | CutTrace',
    description: 'Step by step: upload an SVG cut file to Cricut Design Space on a computer, iPhone or Android, and size it correctly.',
    h1: 'How to upload an SVG to Cricut Design Space',
    lead: 'A quick guide to getting your SVG into Design Space and cutting it at the right size.',
    guide: [
      'Open Cricut Design Space and start a new project.',
      'Click Upload, then Upload Image.',
      'Choose Browse and pick the SVG you downloaded.',
      'Select the uploaded image and click Add to Canvas.',
      'Check the size in the top toolbar and adjust it if needed, keeping the lock closed so it doesn’t stretch.',
      'Click Make, choose your material, and cut.',
    ],
    sections: [
      ['Tip', 'If your design has separate pieces you want to keep together, select them all and use Attach before cutting.'],
    ],
  },
  {
    slug: 'how-to-import-svg-into-lightburn',
    title: 'How to Import an SVG into LightBurn | CutTrace',
    description: 'Step by step: import an SVG into LightBurn for laser engraving, check the size, and set it to fill.',
    h1: 'How to import an SVG into LightBurn',
    lead: 'Get your SVG into LightBurn and ready to engrave.',
    guide: [
      'Open LightBurn and choose File, then Import (or drag the SVG onto the workspace).',
      'Select your SVG. CutTrace files are sized in millimeters.',
      'Check the width and height in the toolbar and adjust if needed.',
      'Set the layer mode to Fill to engrave the black areas, or Line to cut the outline.',
      'Run a small test on scrap material before the real piece.',
    ],
    sections: [],
  },
];

export const legal = [
  {
    slug: 'privacy',
    title: 'Privacy Policy | CutTrace',
    h1: 'Privacy Policy',
    body: [
      'Last updated: December 2026.',
      'Your photos are processed entirely in your browser, on your own device. We never upload, see or store them.',
      'Your browser stores two small things for CutTrace: how many free downloads you have used, and your license key if you buy a plan. They stay on your device.',
      'Payments are handled by Lemon Squeezy, our merchant of record. When you buy, Lemon Squeezy processes your payment and email under its own privacy policy, and checks license keys for us.',
      'Our website is hosted on GitHub Pages, which may keep standard server logs such as IP addresses.',
      'Questions: contact us through the email on your receipt.',
    ],
  },
  {
    slug: 'terms',
    title: 'Terms of Use | CutTrace',
    h1: 'Terms of Use',
    body: [
      'Last updated: December 2026.',
      'CutTrace turns images you provide into SVG files. Only use images you own or have permission to use.',
      'Free use includes 3 downloads per device. Paid plans give unlimited downloads while active, renew automatically, and can be cancelled any time through the link in your receipt email.',
      'The service is provided as is. Check files before cutting or engraving expensive materials.',
    ],
  },
];

export { howItWorks, commonFaq };
