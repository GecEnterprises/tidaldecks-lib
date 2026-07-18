import type {Config} from '@docusaurus/types';
import type * as Preset from '@docusaurus/preset-classic';
import {themes as prismThemes} from 'prism-react-renderer';

const config: Config = {
  title: 'TidalDecks',
  tagline: 'Live-code the decks',
  future: {v4: true},
  url: 'https://gecenterprises.github.io',
  baseUrl: '/tidaldecks/',
  organizationName: 'GecEnterprises',
  projectName: 'tidaldecks',
  onBrokenLinks: 'throw',
  i18n: {defaultLocale: 'en', locales: ['en']},
  presets: [
    [
      'classic',
      {
        docs: {sidebarPath: './sidebars.ts'},
        blog: false,
        theme: {customCss: './src/css/custom.css'},
      } satisfies Preset.Options,
    ],
  ],
  themeConfig: {
    colorMode: {respectPrefersColorScheme: true},
    navbar: {
      title: 'TidalDecks',
      items: [
        {
          type: 'docSidebar',
          sidebarId: 'docs',
          position: 'left',
          label: 'Documentation',
        },
        {
          href: 'https://github.com/GecEnterprises/tidaldecks',
          label: 'GitHub',
          position: 'right',
        },
      ],
    },
    footer: {
      style: 'dark',
      links: [
        {
          title: 'Project',
          items: [
            {label: 'Get started', to: '/docs/intro'},
            {
              label: 'Source',
              href: 'https://github.com/GecEnterprises/tidaldecks',
            },
          ],
        },
      ],
      copyright: `Copyright © ${new Date().getFullYear()} Gec Enterprises. Built with Docusaurus.`,
    },
    prism: {
      additionalLanguages: ['haskell'],
      theme: prismThemes.github,
      darkTheme: prismThemes.dracula,
    },
  } satisfies Preset.ThemeConfig,
};

export default config;
