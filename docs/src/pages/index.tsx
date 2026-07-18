import type {ReactNode} from 'react';
import Link from '@docusaurus/Link';
import Layout from '@theme/Layout';

import styles from './index.module.css';

export default function Home(): ReactNode {
  return (
    <Layout
      title="TidalDecks"
      description="Tidal-inspired live coding for DJ operations">
      <main className={styles.main}>
        <div className="container">
          <h1>TidalDecks</h1>
          <p>
            A TidalCycles-inspired Haskell environment for controlling DJ
            software over OSC.
          </p>
          <div className={styles.links}>
            <Link to="/docs/intro">Get started</Link>
            <Link to="/docs/architecture">Architecture</Link>
          </div>
        </div>
      </main>
    </Layout>
  );
}
