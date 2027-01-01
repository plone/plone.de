/**
 * OVERRIDE Maps/View.jsx
 * REASON: Keep the consent check (IfConfirm) for maps on Volto 18.
 *   @kitconcept/volto-dsgvo-banner 4.x customizes Maps/Body.jsx, which does not
 *   exist in Volto 18, so maps would load without consent.
 * SOURCE: @kitconcept/volto-dsgvo-banner 2.3.2
 * REMOVE: when upgrading to Volto 19.
 */

import React from 'react';
import { injectIntl } from 'react-intl';
import PropTypes from 'prop-types';
import cx from 'classnames';
import { compose } from 'redux';
import { withBlockExtensions } from '@plone/volto/helpers';

import { IfConfirm } from '@kitconcept/volto-dsgvo-banner/components';

/**
 * View image block class.
 * @class View
 * @extends Component
 */

const View = ({ data, intl }) => (
  <IfConfirm module="google">
    <div
      className={cx(
        'block maps align',
        {
          center: !Boolean(data.align),
        },
        data.align,
      )}
    >
      <div
        className={cx('maps-inner', {
          'full-width': data.align === 'full',
        })}
      >
        <iframe
          title={data.title}
          src={data.url}
          className="google-map"
          frameBorder="0"
          allowFullScreen
        />
      </div>
    </div>
  </IfConfirm>
);

/**
 * Property types.
 * @property {Object} propTypes Property types.
 * @static
 */
View.propTypes = {
  data: PropTypes.objectOf(PropTypes.any).isRequired,
};

export default compose(injectIntl, withBlockExtensions)(View);
