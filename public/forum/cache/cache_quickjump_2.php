<?php

if (!defined('PUN')) exit;
define('PUN_QJ_LOADED', 1);

?>				<form id="qjump" method="get" action="viewforum.php">
					<div><label><?php echo $lang_common['Jump to'] ?>

					<br /><select name="id" onchange="window.location=('viewforum.php?id='+this.options[this.selectedIndex].value)">
						<optgroup label="favorites">
							<option value="2"<?php echo ($forum_id == 2) ? ' selected="selected"' : '' ?>>Favorite Quotes</option>
						</optgroup>
						<optgroup label="suggestions">
							<option value="4"<?php echo ($forum_id == 4) ? ' selected="selected"' : '' ?>>Suggest a Quote</option>
						</optgroup>
						<optgroup label="help">
							<option value="3"<?php echo ($forum_id == 3) ? ' selected="selected"' : '' ?>>Find a Quote</option>
					</optgroup>
					</select>
					<input type="submit" value="<?php echo $lang_common['Go'] ?>" accesskey="g" />
					</label></div>
				</form>
